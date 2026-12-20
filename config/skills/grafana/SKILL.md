---
name: grafana
description: Read Grafana alerts, dashboards, datasources, and Prometheus/Loki (OTEL) metrics or logs using the read-only grafana-read CLI. Use when investigating production issues, checking alert state, or querying service metrics.
user-invocable: true
---

# Grafana / OTEL

Standard read-only Grafana integration. `grafana-read` only sends GET
requests; never change dashboards, alerts, or data.

## Setup

Set `GRAFANA_URL` and `GRAFANA_TOKEN` (or put them in
`~/.config/grafana/url` and `~/.config/grafana/token`, chmod 600). Use a
read-only service account token. Check with `grafana-read health`.

## Commands

```sh
grafana-read health
grafana-read datasources --type prometheus --json
grafana-read datasources --type loki --json
grafana-read alerts --firing-only --json
grafana-read dashboards --query checkout --json

# Prometheus metrics (OTEL metrics land here)
grafana-read query --datasource <uid> --type prometheus \
  --query 'sum(rate(http_requests_total{service="checkout",status=~"5.."}[5m]))' \
  --start now-1h --end now --step 1m

# Loki logs (OTEL logs land here)
grafana-read query --datasource <uid> --type loki \
  --query '{app="checkout-service"} |= "error"' \
  --start now-1h --end now --limit 200
```

All commands support `--json`. `--start`/`--end` accept `now`, `now-6h`,
Unix seconds, or ISO timestamps. Prometheus `--step` accepts `auto` or a
duration like `60s`. For Prometheus markdown output, `--limit` caps the
number of series; for Loki it caps total log lines.

## Working with it

1. Start from `alerts --firing-only` and `dashboards --query <service>` to
   find the right signal.
2. Look up the datasource UID once and reuse it.
3. Keep queries time-bounded and selective; use `--json` when you need exact
   values or labels. Do not dump huge unbounded ranges.
4. Correlate timestamps across metrics, logs, Slack, and deploys.

Used by `bug-shield` and as the metrics capability for ad-hoc investigations.
