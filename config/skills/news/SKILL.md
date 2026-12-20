---
name: news
description: Fetch recent news from Hacker News, Reuters, Guardian, NPR, Al Jazeera, Ars Technica, The Verge, and optionally X, rank what matters, and summarise it. Use when the user asks for the news, daily news digest, or invokes the news background task.
user-invocable: true
---

# News

Fetches RSS/Atom feeds (plus optional X search) and ranks recent articles so
the user sees what matters instead of every headline.

## Configuration

`~/.notes/agents/news.json` (override with `NEWS_CONFIG_FILE`):

```json
{
  "lookback_hours": 24,
  "max_per_source": 4,
  "topics": ["software engineering", "programming", "zig", "AI", "security"],
  "sources": [
    {"name": "hackernews", "type": "rss", "url": "https://hnrss.org/frontpage"},
    {"name": "reuters", "type": "rss", "url": "https://news.google.com/rss/search?q=when:24h+site:reuters.com&..."},
    {"name": "x", "type": "x", "accounts": ["dhh", "simonw"], "query": ""}
  ]
}
```

- Any RSS 2.0 or Atom feed works; HN includes points/comments automatically.
- Reuters has no working public RSS feed, so the default uses Google News
  RSS filtered to `site:reuters.com` for the last 24h.
- X has no public RSS. Nitter/RSSHub instances are mostly dead, so X uses the
  X API v2 recent search when `X_BEARER_TOKEN` is set and `accounts` or
  `query` is configured. Without those it is skipped with a warning.
- `topics` are the user's interests; edit them freely.

## Ranking

Each article gets a deterministic score:

- topic match: +4 in the title, +2 in the summary
- cross-source coverage: +3 per extra source covering the same story
- engagement: up to +8, log-scaled from HN points/comments or X likes/reposts/replies
- recency: up to +3, decaying across the lookback window

Near-duplicate headlines are clustered so the same story appears once with an
"Also covered by" line. `max_per_source` keeps one feed from crowding out the
rest.

## Commands

```sh
news                              # top 10 ranked articles, markdown
news --limit 15                   # more items
news --since-hours 48             # wider window
news --source hackernews          # one or more --source flags
news --max-per-source 2           # tighter source cap; 0 disables
news --json                       # structured output
news | digest add news            # store in today's daily digest
```

## When invoked

1. Run `news` (or `news --json` if you need to filter or cross-check).
2. Pick the handful of genuinely important stories, not simply the top N by
   score. Prefer stories that match the user's interests, are covered by more
   than one source, or have strong engagement; call out why each matters.
3. Summarise in a few bullets grouped by theme (or by source when useful),
   keeping the link and source. Mention skipped sources only if they matter.
4. Save the tool's markdown to the digest with `news | digest add news`
   unless the user says not to.
