"""Check launcher arguments without loading models or accessing the network."""

import os
from pathlib import Path
import subprocess
import tempfile
import unittest


LAUNCHER = Path(__file__).resolve().parents[1] / "bin" / "llm"


class LauncherTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix="llm-test-")
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        self.environment = {
            key: value for key, value in os.environ.items()
            if not key.startswith(("LLM_", "LLAMA_ARG_"))
        }
        self.environment.pop("radv_enable_unified_heap_on_apu", None)
        self.environment.update(
            PATH=f"{self.root}:{os.environ['PATH']}",
            LLM_MODELS_DIR=str(self.root / "models"),
            TEST_PLATFORM="Linux",
        )
        scripts = {
            "uname": '#!/bin/bash\nprintf "%s\\n" "$TEST_PLATFORM"\n',
            "llama-server": (
                '#!/bin/bash\nprintf "%s\\n" "$@"\n'
                'printf "%s\\n" --test-radv-heap "${radv_enable_unified_heap_on_apu:-unset}"\n'
            ),
            "hf": '#!/bin/bash\necho "Unexpected download" >&2\nexit 1\n',
        }
        for name, contents in scripts.items():
            path = self.root / name
            path.write_text(contents)
            path.chmod(0o755)
        models = {
            "qwen4-35b-a3b": [
                "UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf",
                "UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf",
                "UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf",
                "UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00002-of-00002.gguf",
            ],
            "qwen35-2b": ["Qwen3.5-2B-UD-Q5_K_XL.gguf"],
            "gemma-4-12b-qat": [
                "gemma-4-12B-it-qat-UD-Q4_K_XL.gguf",
                "mtp-gemma-4-12B-it.gguf",
            ],
        }
        for profile, filenames in models.items():
            for filename in filenames:
                path = self.root / "models" / profile / filename
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text("fixture")

    def launch(self, profile="qwen4", **environment):
        result = subprocess.run(
            ["bash", str(LAUNCHER), profile],
            env=self.environment | environment,
            capture_output=True, text=True, check=True,
        )
        return result.stdout.splitlines()[1:]

    def assert_option(self, arguments, option, value):
        self.assertIn(option, arguments)
        self.assertEqual(arguments[arguments.index(option) + 1], value)

    def test_linux_gpu_baseline(self):
        arguments = self.launch()
        for option, value in {
            "--fit": "off", "--load-mode": "mmap", "--lazy-mode": "on",
            "--device": "Vulkan0", "--moe-cache-mib": "0",
            "-ngl": "all", "-c": "65536", "-np": "1",
            "-ot": "per_layer_token_embd=CPU", "-ctk": "q8_0", "-ctv": "q8_0",
            "-b": "512", "-ub": "256", "--cache-ram": "0",
            "--test-radv-heap": "true",
        }.items():
            self.assert_option(arguments, option, value)
        self.assertIn("--no-mmproj", arguments)
        self.assertNotIn("--spec-type", arguments)
        self.assertNotIn("--cpu-moe", arguments)
        self.assertTrue(arguments[arguments.index("-m") + 1].endswith(
            "UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf"
        ))

    def test_linux_requires_engram_shard(self):
        shard = self.root / "models/qwen4-35b-a3b/UD-IQ4_XS"
        (shard / "Qwen4-35B-A3B-UD-IQ4_XS-00002-of-00002.gguf").unlink()
        with self.assertRaises(subprocess.CalledProcessError) as failure:
            self.launch()
        self.assertIn("Unexpected download", failure.exception.stderr)
        self.assertNotIn("Starting: llama-server", failure.exception.stdout)

    def test_linux_mtp_disabled(self):
        arguments = self.launch(LLM_MTP="0")
        self.assertNotIn("--spec-type", arguments)
        self.assertNotIn("--spec-draft-n-max", arguments)
        self.assert_option(arguments, "--device", "Vulkan0")

    def test_linux_overrides(self):
        arguments = self.launch(
            LLM_CONTEXT="4096", LLM_MTP="1", LLM_DRAFT_MAX="4",
            LLM_GPU_LAYERS="8", radv_enable_unified_heap_on_apu="false",
        )
        for option, value in {
            "-c": "4096", "--spec-type": "draft-mtp",
            "--spec-draft-n-max": "4", "--device": "Vulkan0",
            "-ngl": "8", "--test-radv-heap": "false",
        }.items():
            self.assert_option(arguments, option, value)

    def test_mac_unchanged(self):
        arguments = self.launch(TEST_PLATFORM="Darwin")
        for option, value in {
            "-ngl": "all", "-c": "16384", "--lazy-mode": "off",
            "-ot": "per_layer_token_embd=CPU", "--spec-type": "draft-mtp",
        }.items():
            self.assert_option(arguments, option, value)
        self.assertNotIn("--cpu-moe", arguments)
        self.assertNotIn("--moe-cache-mib", arguments)
        self.assertTrue(arguments[arguments.index("-m") + 1].endswith(
            "UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf"
        ))

    def test_other_profiles_unchanged(self):
        for profile in ("qwen", "gemma"):
            with self.subTest(profile=profile):
                arguments = self.launch(profile)
                self.assert_option(arguments, "-ngl", "99")
                self.assert_option(arguments, "-c", "16384")
                self.assertNotIn("--cpu-moe", arguments)
                self.assertNotIn("--moe-cache-mib", arguments)


if __name__ == "__main__":
    unittest.main()
