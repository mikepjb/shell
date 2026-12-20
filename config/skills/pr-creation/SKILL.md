---
name: pr-creation
description: Create a GitHub PR for a completed block using gh, with a minimal placeholder title and body naming only the block so the human writes the PR description. Use when the user asks to open or submit a PR for a finished block.
user-invocable: true
---

# PR Creation

Opens a PR for a completed block. The human author owns the PR title and
description: this skill intentionally does not generate a summary, test plan,
or other prose.

## 1. Identify the block and base

- Block name: from the user's argument, the current branch, or the named Hex
  plan entry. Use the block name verbatim.
- Base branch: `main` by default, or the base the user/plan specifies (for
  stacked blocks, the parent block branch).
- Confirm the repo and auth: `git remote -v` and `gh auth status --active`.

## 2. Pre-flight

Stop and report instead of fixing silently when:

- the working tree is dirty (`git status --porcelain`); never commit or stash
  without the user's instruction;
- the branch is the base branch or has no commits ahead
  (`git log <base>..HEAD --oneline`);
- the block's tests/validation have not been run (run the relevant checks or
  state clearly what is missing; do not claim they passed);
- a PR already exists for the branch:
  `gh pr list --head <branch> --state open --json url,title`.

Show `git diff --stat <base>...HEAD` briefly so the user sees what is included.

## 3. Push and create

1. Push without rewriting history: `git push -u origin HEAD`. Never force
   push, and never push a different branch.
2. Create the PR with only block identification:

   ```sh
   gh pr create --base <base> --title "<block name>" --body "Block: <block name>"
   ```

   Add `--draft` only if the user asks.
3. Do not use `gh pr create --fill`. Do not add summaries, file lists, test
   plans, screenshots, or generated prose to the body; those belong to the
   human. Only expand the description if the user explicitly asks in this
   session.
4. If `gh` fails (auth, remote, hook, validation), report the error and stop.

## 4. Finish

- Output the PR URL and tell the user the placeholder title/description are
  ready for them to replace.
- If a Hex plan file tracks the block, leave its state update to the Hex block
  workflow unless asked; report the PR URL so the block can be marked
  SUBMITTED.
