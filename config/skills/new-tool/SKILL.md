---
name: new-tool
description: Create a small reliable CLI tool when a repeated manual or agent workflow keeps failing, with agent-friendly JSON output, tests, and shell dotfiles integration. Use when the user wants to build a new helper tool or automate a recurring development task.
user-invocable: true
---

# New Tool

Create a tool only when a repeated problem has a deterministic, reusable
solution. Prefer extending an existing tool or a skill first; do not build a
tool for a one-off.

## 1. Define the contract

- Who calls it: agent, human, or both.
- Inputs, outputs, exit codes, and failure behaviour.
- What existing tool/skill it replaces or composes with.
- Where it belongs: repo tool in `bin/` (symlinked to `~/.local/bin` by
  `./bin/reload`), project tool, or just a skill instruction.

## 2. Implementation defaults

Follow this shell repo's conventions:

- Single-file Python 3 stdlib tool in `bin/<name>` (executable, no third-party
  dependencies) unless the task clearly needs another language. Bash is fine
  for trivial wrappers.
- Verb-first subcommands (`add`, `show`, `search`, ...), `--help`, and no
  interactive prompts.
- Human-readable Markdown/text by default and `--json` for structured output
  that an agent can parse. Keep JSON stable and documented.
- Exit codes: 0 success, 2 config/usage/input error, 1 runtime/API failure.
  Write errors to stderr prefixed with `<tool>:`; never print secrets.
- Make side-effect boundaries explicit: read-only tools must only use read
  operations; mutating tools need a dry-run default or `--apply` and clear
  confirmation for destructive actions.
- Bound resources: timeouts on network calls, pagination/limit caps, bounded
  file reads, atomic writes for state files.
- Config/paths via env vars with sensible defaults, and test overrides for
  API base URLs and directories. Use big-endian variable names
  (`connection_delay_ms_max`) and `snake_case`, functions <=70 lines.
- Keep the script self-contained and readable; add a module docstring with
  purpose and key setup requirements.

## 3. Integrate

- Run `./bin/reload` so `bin/<name>` is linked and skills are live.
- If there is an agent workflow around it, add `config/skills/<name>/SKILL.md`
  describing setup, commands, read-only rules, and when to invoke it.
- Update existing skills that should use the new tool rather than calling
  APIs directly.

## 4. Test before finishing

Test observable behaviour and failure paths:

- Happy path with realistic input; empty/no-match case; invalid arguments.
- Auth/config missing, upstream error/timeout, and partial failure handling.
- `--json` parses as valid JSON and includes expected fields.
- For network tools, use a local fake HTTP server or fake CLI on `PATH` (see
  how `scout`, `slack-read`, `grafana-read` are tested).
- Run `python3 -m py_compile bin/<name>` and `bin/check bin/<name>`; clean up
  generated `__pycache__`. Verify the tool works from `PATH` after reload.
- Never log tokens; confirm read-only tools enforce read-only HTTP methods.
