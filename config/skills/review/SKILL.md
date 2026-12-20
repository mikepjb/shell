---
name: review
description: First-pass review of a PR, branch, or teammate's change, summarised in the session. Never posts comments or reviews to GitHub. Use when the user asks to review a PR, someone else's work, or a diff before submitting.
user-invocable: true
---

# Review

First-pass review for the user's eyes only. Output a summary in the session;
never post comments, reviews, or approvals to GitHub (`gh pr review`,
`gh pr comment`, or API writes are off limits). Keep the working tree
untouched unless the user explicitly asks for a fix afterwards.

## 1. Identify what to review

Use whatever the user supplies:

- **PR number or URL** in the current repo:
  `gh pr view <ref> --json number,title,body,author,baseRefName,headRefName,url,commits,files`
  and `gh pr diff <ref>`. Work from the diff alone; do not check out the PR.
- **A branch or commit range**: `git diff <base>...HEAD` and
  `git log <base>..HEAD --oneline`.
- **No reference given**: if the working tree is dirty, review
  `git diff HEAD`; otherwise compare the current branch with `main`.

If `gh` is unauthenticated for a PR, say so and fall back to a local ref if
the branch exists locally. Read the PR title, body, and commit messages so
the review knows what the change claims to do.

## 2. Find the standards sources

Check the repo for `AGENTS.md`, `CONTRIBUTING.md`, `CODING_STANDARDS.md`, or
similar and pass them to the review. On top of repo docs, use the smell
baseline below; repo standards override it and every smell is a judgement
call, not a hard violation. Skip anything tooling already enforces.

- **Mysterious name**: name does not reveal intent -> rename.
- **Duplicated code**: same shape in multiple hunks/files -> extract once.
- **Feature envy**: code reaches into another type's data -> move it.
- **Data clumps**: same fields travel together -> bundle into a type.
- **Primitive obsession**: primitive stands in for a domain concept -> small type.
- **Repeated switches**: same cascade on the same type -> polymorphism/map.
- **Shotgun surgery**: one change touches scattered files -> gather it.
- **Divergent change**: one module edited for unrelated reasons -> split.
- **Speculative generality**: unused parameters/hooks/abstraction -> delete.
- **Message chains**: long `a.b().c().d()` walk -> hide behind one method.
- **Middle man**: mostly delegates -> call the target directly.
- **Refused bequest**: subclass ignores what it inherits -> composition.

## 3. Run two sub-agents in parallel

Both get the diff command, the commit list, the PR title/body, and the
standards sources plus smell baseline.

- **Correctness and risk**: bugs, wrong logic, unhandled errors, boundary and
  concurrency cases, security issues, data migration/rollback risk, missing or
  misleading tests. Ask: could this break in production? Brief: "Cite
  file:line and quote the hunk; group as Blocking or Worth fixing; under 400
  words."
- **Design and consistency**: fit with existing patterns, repo standards,
  simplicity/slop, the smell baseline, naming, tests that add little value.
  Brief: "Cite file:line and quote the hunk; mark each as a judgement call
  unless it breaks a documented standard; under 400 words."

## 4. Report in the session

Present:

```
## Summary
One short paragraph: what the change does and whether it looks ready.

## Correctness and risk
(findings, or "No blocking issues found.")

## Design and consistency
(findings, or "Looks consistent with the codebase.")

## Questions / suggestions
Only things worth asking the author; omit if none.
```

Lead with blocking issues. Include `file:line` references and keep findings
specific and short. Do not merge the two axes into one ranked list; report
them separately so one does not hide the other. If there is nothing
substantive to flag, say so plainly.
