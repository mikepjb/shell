---
name: research
description: Investigate a longer-term question or area (technology options, performance approaches, build-vs-buy) and write a research note to ~/.notes/inbox/research-<title>.md. Use when the user asks to research, compare options, or investigate an open-ended question.
user-invocable: true
---

# Research

Longer-term thinking and investigation. The output is a durable note in
`~/.notes/inbox/`, plus a short answer in the session.

## 1. Frame the question

Turn the user's topic into a clear question and decision context:

- What decision or outcome is this feeding?
- Constraints: time, existing stack, cost, team, operational burden, risk.
- Evaluation criteria and what evidence would change the recommendation.
- Scope boundaries: what is explicitly out of scope.

If the user gave a broad area, choose the most useful concrete framing and
state it briefly rather than stalling.

## 2. Gather evidence

Use the cheapest reliable sources first and cite everything:

- Local code, docs, notes (`~/.notes`), and running experiments or spikes.
- Official docs, release notes, issue trackers, benchmarks, and primary
  sources; use web fetch for current facts. Record URL and access date.
- Use parallel sub-agents for independent options or question branches so
  context stays clean.
- When comparing performance or behaviour that matters, prefer a small
  reproducible spike over speculation; keep the numbers and method.

Separate facts from assumptions and note where evidence is weak or missing.

## 3. Compare and recommend

For each option: how it works, strengths, costs/risks, operational burden,
fit with constraints, and unknowns. Prefer a compact comparison table when
there are three or more options. End with a recommendation (or a clear
"depends on X vs Y" decision tree) and what you would verify next.

## 4. Write the note

Create the directory if needed and write
`~/.notes/inbox/research-<kebab-case-title>.md`:

```markdown
# <Title>

_<date> - <one-line question>_

## TL;DR
Recommendation and the two or three reasons that decide it.

## Context and criteria
...

## Findings / options
...

## Tradeoffs and risks
...

## Open questions / next steps
...

## Sources
- <title> - <url> (accessed <date>)
- <local path or experiment note>
```

Then summarise the answer in a few lines in the session, leading with the
recommendation, and give the note path.
