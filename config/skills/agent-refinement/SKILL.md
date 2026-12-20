---
name: agent-refinement
description: Improve AGENTS.md instructions after a concrete agent failure or repeated correction, keeping rules specific and avoiding vague taste or default-behaviour bloat. Use when the user wants to update AGENTS.md based on a problem that just happened.
user-invocable: true
---

# Agent Refinement

AGENTS.md should capture non-obvious, durable rules that prevent real failures.
Most prompt bloat is not worth it: vague taste ("write clean code", "be
careful") and default model behaviour ("think step by step", "read files
before editing") rarely help and can add noise. Change it only in response to
a concrete observed problem.

## 1. Establish the failure

Ask/derive from the recent session, diff, or user report:

- What went wrong, concretely? Quote the output or code if available.
- Did the agent lack a project fact, ignore an existing instruction, or make a
  judgement call?
- Is this really an AGENTS.md problem, or a tooling/harness/skill/doc gap?
  Fix the root cause there if possible.

## 2. Find the right file and existing coverage

- Read the relevant `AGENTS.md` first (global `~/.config/crush/AGENTS.md` is a
  symlink to this repo's `config/AGENTS.md`; projects may also have local
  `AGENTS.md` files).
- Check for an existing rule that covers it. Improve or tighten that rule
  instead of adding a duplicate.
- Scope: global for cross-project habits; project-local for repo paths,
  commands, and conventions.

## 3. Inclusion test

Add a rule only if all are true:

- It is tied to an observed failure or a non-obvious project fact.
- It is specific, actionable, and testable (a concrete trigger and action).
- It is stable across tasks, not a one-off workaround.
- It is not already default model behaviour and not already stated in this
  file or a loaded skill.
- It is short enough to be read and followed. Prefer one sentence or a
  concrete example over an essay.

Do not add: vague quality adjectives, personality/taste preferences,
step-by-step reasoning instructions, duplicates of tool descriptions, or
"always" rules where a narrow trigger is more accurate.

## 4. Edit and verify

- Make the smallest diff: add one focused bullet, tighten an existing one, or
  remove an obsolete/contradictory rule.
- Keep the file's existing structure and style; use concrete examples for
  naming/format rules if helpful.
- Show the diff summary in the session and explain the failure it prevents.
- If the change is global, note that a fresh session picks it up; check the
  symlink if the file lives in the dotfiles repo.
