---
name: sweep
description: Tidying sweep (sōji) for email and Slack, recommending concrete cleanups (archive rules, noisy senders, rare or messy channels) without applying destructive changes. Use when the user asks to tidy up, declutter, review noisy email, or clean up Slack.
user-invocable: true
---

# Sweep

Named after sōji, the Zen cleaning practice. Inspect and recommend tidy-ups;
never delete, archive, leave, or rename anything without the user's explicit
go-ahead.

## Email

`mail-list` reads headers only from the Proton Maildir (default
`~/Maildir/Proton/INBOX`; override with `--maildir` or `MAIL_LIST_MAILDIR`).
It never reads bodies or modifies mail.

```sh
mail-list --limit 50                    # newest 50 headers
mail-list --by-sender --limit 30        # noisiest senders, unread counts
mail-list --sender '*@github.com' --subject 'digest'
mail-list --since 7d --unread-only
mail-list --json                        # structured output
```

Look for recurring low-value senders, notification patterns, and large unread
backlogs. Propose concrete `proton-archive` rules (sender wildcard or subject
substring) and show the exact rules to paste; the user applies them. Do not
run `proton-archive --apply` yourself unless asked.

## Slack

Read-only via `slack-read` (see the `slack` skill). Never write to Slack.

```sh
slack-read whoami
slack-read channels --include-dms --json
slack-read history <channel> --since 30d --limit 5 --json
```

Look for cleanup candidates: channels with very few members, empty or stale
purposes, archived channels, confusing/duplicate names, and quiet channels
(check recent history before calling one dead; avoid spamming history calls).
Recommend concrete actions (archive/leave/rename/add purpose) for the user to
do in Slack.

## Report

Present findings grouped by area with evidence (sender + counts/subjects, or
channel + member/purpose/activity) and a short recommendation per item. Flag
uncertainty; never present a recommendation as an automatic action. Store a
summary in the digest with `digest add sweep` when useful for a later tidy-up
session.
