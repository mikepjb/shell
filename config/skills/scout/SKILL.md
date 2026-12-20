---
name: scout
description: Check configured work and personal repos for open PRs (draft and ready), recently merged PRs, new releases, and unfamiliar contributors. Use when the user asks what is going on with their repos or invokes the scout background task.
user-invocable: true
---

# Scout

Background check of repository activity across private work and personal
lists. Read-only: it only lists PRs, merges, and releases.

## Configuration

Repos live in `~/.notes/agents/scout-repos.json` (override with
`SCOUT_REPOS_FILE`), with `work` and `personal` lists:

```json
{
  "work": ["https://github.com/loveholidays/backend"],
  "personal": ["https://codeberg.org/ziglang/zig"]
}
```

Full URLs, `host/owner/repo`, `owner/repo` (defaults to github.com), and
markdown links are accepted; `.git` suffixes and trailing slashes are
ignored.

- GitHub repos use the `gh` CLI and need `gh auth login` (or `GH_TOKEN`).
- Codeberg repos use its public API; set `SCOUT_CODEBERG_TOKEN` only if a
  private repo needs it.
- Other hosts are reported as unsupported errors.

State (last scan, known authors, seen merges and releases) lives in
`~/.local/share/scout/state.json` (override with `SCOUT_STATE_DIR`).

## Commands

```sh
scout                                   # all lists, markdown, last 7 days of merges and releases
scout --list work                       # only one list
scout --lookback-days 14                # widen the recent-changes window
scout --json                            # structured output for analysis
scout | digest add scout                # store in today's daily digest
```

For each repo it reports:

- open PRs, labelled `DRAFT` or `READY` with review decision, author, and URL
- PRs merged since the previous scan (or the lookback window on first run)
- non-draft releases published in the same window
- new contributors: PR authors not seen on that repo before, so people from
  other teams show up under "New contributors"

First run records a baseline and does not flag everyone as new. Failed repos
keep their prior state and are reported with an error; other repos still scan.

## When invoked

1. Run `scout` (or `scout --json` if you need to filter).
2. Tell the user what is going on: new contributors first, then open PRs
   grouped by list/repo, then recent merges and releases. Keep PR numbers,
   authors, and URLs. Call out draft vs ready and anything requesting review.
3. Save the markdown report to the digest with `scout | digest add scout`
   unless the user says not to.
