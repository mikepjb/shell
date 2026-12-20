---
name: what-is-next
description: Read the project notes in ~/.notes/projects and suggest a short, prioritised list of concrete next ideas or actions. Use when the user asks what to do next, wants ideas for their projects, or invokes what-is-next.
user-invocable: true
---

# What Is Next

Turn project notes into a short list of ideas for what to work on next.
Read-only: do not edit or reorganise the notes.

## Sources

- `~/.notes/projects/*.md` - the main input.
- `~/.notes/main.md` - current high-level goals, used to judge alignment.
- Optionally `~/.notes/today-notes.md`, `~/.notes/plans/`, or recently
  modified notes when the user wants momentum-aware suggestions.
- If the user names a project or topic, restrict the scan to matching notes.

Skip empty notes, templates, archived material, and items already marked
done, shipped, or cancelled.

## Read the notes

For each project, collect:

- Open loops: TODOs, unchecked boxes, open questions, "needs", "we should",
  unfinished stages, or half-finished checklists.
- Ideas: product ideas, experiments, writing topics, and backlog items.
- Blockers: decisions waiting on someone, missing information, or small
  unblocked prep steps.
- Momentum: dates, recent edits, and recently completed work, so finished
  items are not suggested again.

Deduplicate related items across notes and ignore stale or superseded lines.

## Choose and rank

Suggest 5 to 8 ideas, or fewer when the notes contain fewer genuine
candidates. Respect an explicit count or project scope from the user. Aim for
a mix of:

- Aligned with `main.md` goals.
- Quick wins with an obvious small next step.
- Momentum on recently active or newly unblocked work.
- One or two fresh angles grounded in existing notes.

Every idea must trace back to the notes; do not invent unrelated projects or
speculative features. Prefer concrete actions over vague themes.

## Present

Give a one-line framing, then a numbered list ordered by usefulness now. For
each idea include:

- **Title** - one sentence on what it is and why it matters.
- Source project note, with `file:line` when useful.
- First concrete next step.
- Rough effort: `S`, `M`, or `L`.

Add a brief reason when the priority is not obvious. If nothing actionable is
present, say so plainly and list the closest open questions or blockers.
