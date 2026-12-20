---
name: github
description: Read GitHub PRs, issues, checks, and repository data using the local gh CLI. Use when reviewing a PR, checking issues, or inspecting GitHub activity. Read-only unless the user explicitly asks for a write.
user-invocable: true
---

# GitHub

Standard GitHub integration is the local `gh` CLI. Check auth with
`gh auth status --active`; if unauthenticated, tell the user to run
`gh auth login` instead of working around it.

## Read-only commands

```sh
gh pr view <number-or-url> --json number,title,body,author,baseRefName,headRefName,url,commits,files
gh pr diff <number-or-url>
gh pr list --repo <owner/repo> --state open --json number,title,author,isDraft,reviewDecision,updatedAt,url
gh pr list --repo <owner/repo> --state merged --search 'merged:>=2026-12-01' --json number,title,author,mergedAt,url
gh release list --repo <owner/repo> --exclude-drafts --json tagName,name,publishedAt,isPrerelease
gh issue list --repo <owner/repo> --state open --search 'timeout' --json number,title,author,labels,updatedAt,url
gh issue view <number> --json title,body,comments
gh search prs 'repo:<owner/repo> is:open' --json number,title,author,url
gh repo view <owner/repo> --json nameWithOwner,description,url
```

Use `--json` for agent work and `--jq` only for tiny filters; check the field
list with `gh <command> --help` when unsure.

## Rules

- Fetch PRs with `gh pr diff`/`gh pr view`; do not `gh pr checkout` unless the
  user asks to work on it locally.
- Never post reviews, comments, labels, issue edits, or PR creation unless the
  user explicitly requests it. The `review` skill is strictly read-only.
- `scout` reads open/merged PRs and releases through `gh`; `bug-shield` uses
  `gh issue`/`gh search` to check for existing reports and fixes.
