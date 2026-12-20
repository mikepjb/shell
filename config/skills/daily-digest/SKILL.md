---
name: daily-digest
description: Pull today's or a past day's collected digest entries (scout, news, and other background tasks) and summarise them. Use when the user asks for their daily digest or daily summary.
user-invocable: true
---

# Daily Digest

A pull-based store for background tasks. Tasks write markdown entries; the
user reads them when they choose, rather than being notified.

Entries live in `~/.local/share/digest/entries/YYYY-MM-DD/<source>.md`, one file
per source per day. Writing an entry replaces that source's earlier entry for
the same day.

## Commands

- `digest show` - print today's entries, grouped by source
- `digest show 2026-12-19` - print another day's entries
- `digest list` - list recent days and which sources have entries
- `digest add <source>` - store markdown read from stdin as today's entry
- `digest path [date]` - print the digest directory

## Producing an entry

Background task skills pipe their report into the store:

```sh
scout | digest add scout
```

## Presenting the digest

1. Run `digest show`. If the user asked for another day (for example
   "yesterday"), run `digest list` and show the matching date.
2. Lead with anything that needs attention: new contributors or unfamiliar
   people on projects, production issues, time-sensitive items.
3. Summarise each source in a few bullets under its own heading. Keep links,
   PR numbers, project names, and people. Do not paste the raw markdown
   unless the user asks to see it.
4. If there are no entries, say so plainly and stop.
