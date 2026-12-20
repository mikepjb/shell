---
name: slack
description: Read Slack channels, messages, threads, and search conversations using the read-only slack-read CLI. Use when the user asks about Slack history, a conversation, what happened in a channel, or an alert/incident reported in Slack.
user-invocable: true
---

# Slack

Standard read-only Slack integration. Every skill uses `slack-read`; never
send, reply, react, or modify Slack.

## Setup

Provide a token in `SLACK_TOKEN` (or `SLACK_USER_TOKEN` / `SLACK_BOT_TOKEN`),
or in `~/.config/slack/token` (chmod 600). Prefer a user token so
`search.messages` works. Grant read scopes only:

`search:read`, `channels:read`, `channels:history`, `groups:read`,
`groups:history`, `im:read`, `im:history`, `mpim:read`, `mpim:history`,
`users:read`.

Check with `slack-read whoami`. If it fails, report the missing token or
scope; do not try to write to Slack or scrape the desktop app.

## Commands

```sh
slack-read whoami
slack-read channels --query payments
slack-read channels --include-dms --json
slack-read search 'from:@alice in:#incidents timeout' --limit 20 --json
slack-read history payments --since 24h --limit 50 --json
slack-read history C01234567 --since 2026-12-19T00:00:00Z
slack-read thread 'https://workspace.slack.com/archives/C01234567/p1766000000000200'
slack-read thread #incidents 1766000000.000200 --json
```

All commands accept `--json` for structured output. `--since` accepts a
duration (`30m`, `24h`, `7d`) or ISO timestamp. `history` returns messages in
chronological order; search defaults to relevance (`--sort timestamp` for
newest first).

## Search tips

- Narrow with Slack modifiers: `from:@user`, `in:#channel`, `after:YYYY-MM-DD`,
  `before:YYYY-MM-DD`, quoted phrases, and `-` exclusions.
- Search is best for finding a conversation; use `history` and `thread` on the
  resulting channel/timestamp for full context.
- Always cite channel name, timestamp, user, and permalink when answering.

Used by `bug-shield` and `sweep` as well as ad-hoc questions.
