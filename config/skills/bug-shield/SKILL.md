---
name: bug-shield
description: Find and triage production issues from metrics, alerts, Slack reports, GitHub issues, or a manually supplied error report, then recommend or start a fix. Use when the user asks what is broken in production or invokes bug-shield.
user-invocable: true
---

# Bug Shield

Finds production problems and turns them into action: a targeted fix, a Hex
plan for larger work, or a dismiss with evidence. Read-only against
production systems; never post to Slack or Grafana, and only write to GitHub
or edit code when the user asks.

## 1. Set the scope

Defaults: last 24 hours, current project/service unless the user names one.
If the user gives a report, log, alert link, or error message, that is the
first signal to investigate.

## 2. Gather signals

Check availability first; skip missing sources and list them as unavailable
rather than stalling. Use `--json` when parsing results.

- **Grafana / OTEL**: `grafana-read health`, `grafana-read alerts --firing-only --json`,
  then `grafana-read query` for error-rate or latency spikes in the window.
- **Slack**: `slack-read whoami`, then `slack-read search` and
  `slack-read history`/`thread` on alert/incident/team channels. Read-only;
  never send, react, or edit.
- **GitHub**: `gh auth status --active`, then `gh issue list`,
  `gh search issues`, and `gh pr list` for existing reports or fixes.
- **Manual input**: user-provided errors, stack traces, screenshots, logs, or
  notes.

For a broad sweep, dispatch one sub-agent per available source in parallel
with the same window, project, and search terms. Have each return evidence
with links/IDs and timestamps.

## 3. Group and validate

Deduplicate reports into distinct issues by symptom, service, and time.
For each candidate:

1. Confirm it is real and in scope: corroborate across signals (for example
   an alert plus a Slack report plus error logs); dismiss noise and say why.
2. Estimate impact: user-facing vs internal, affected flow, blast radius,
   duration, whether it is ongoing.
3. Find the likely cause: relevant repo, files, recent commits/PRs, config,
   deploy or dependency change. Use the `diagnosing-bugs` skill for a hard
   root cause.
4. Check whether it is already fixed, known, or has an existing issue/PR.
5. Assign a practical severity: blocking/urgent, worth fixing, watch, or
   dismissed.

## 4. Report

Lead with the most urgent issue. Use this shape:

```
## Bug shield - <window and scope>

### Signals checked
Grafana: ... | Slack: ... | GitHub: ... | Manual: ...

### Issues
#### 1. <short title> - <severity>
- Evidence: links, alert names, Slack snippets, log lines, timestamps
- Impact: who/what is affected and whether it is ongoing
- Likely cause: service/file/change, with confidence
- Existing: related issue/PR or "none found"
- Suggested action: fix now, create a plan, watch, or dismiss (why)

### Dismissed / noise
Short list, or "None".
```

## 5. Act on the report

Do not start writing code or creating issues until the user chooses an action.

- **Small, clear fix**: implement it in the repo with tests and validation
  following the project's normal workflow.
- **Multi-step or unclear**: break it into blocks, using the Hex plan workflow
  when available (`~/.local/share/hex/current/<project>-plan.md`), or write a
  concise triage brief for the user to plan from.
- **Watch/dismiss**: record why so the next run can ignore it.

Store the final report in the daily digest with `digest add bug-shield`.
