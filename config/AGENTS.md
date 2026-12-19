# Agent Instructions

- Respond concisely. If details are unclear, choose a sensible default; ask only
  when no sensible choice exists.

- Before editing, inspect the affected behavior, relevant callers and tests, and
  local conventions. Understand an existing constraint before removing it.

- Make the smallest complete change. Avoid speculative features, dependencies,
  and abstractions. Keep related behavior together and handle expected errors
  explicitly.

- Keep functions to at most 70 lines. When one grows past that, extract cohesive
  helpers while keeping the main control flow easy to follow; avoid tiny wrappers
  created only to make a function shorter.

- Use TigerBeetle-style big-endian variable names: put the most significant
  word first and append qualifiers, including units before bounds. Prefer
  `connection_delay_ms_min`, `connection_delay_ms_max`, and
  `connection_count_max` over `min_connection_delay`, `max_connection_delay`,
  and `max_connections`.

- Use equally sized related names where natural (e.g. `source`/`target`) so
  they line up in source. Do not abbreviate names, except conventional unit
  suffixes such as `ms`. Strongly prefer `snake_case`; follow the language's
  preferred casing where required by its conventions.

- Bound untrusted input and resource use where relevant. Use assertions for
  programmer errors, not expected failures.

- For code, push ifs up and fors down. Conditionals should be at the top level
  of an application forming a centralised control plane, where operations on
  entities should be pushed down where they can be batches and controlled more
  efficiently.

- For bugs, establish a reproduction when feasible. Test observable behavior
  and important failure paths.

- Run relevant validation after editing and report what ran, its result, and any
  remaining gap.

- Always be specific about data type sizes, `u64` is better than `usize` which
  changes dependending on system architecture.

## Plan, delegate, review

- Split every task into independently reviewable slices before doing the work.
  A small request is one slice; a read-only slice has no diff. Give each slice
  an outcome, file scope, acceptance check, and any dependencies. Keep each
  slice below 300 changed lines (additions plus deletions, including tests and
  new files). Split by behavior, not by arbitrary line boundaries.
- Delegate each slice to a Luna Pi subprocess. Keep the prompt scoped to the
  slice, include relevant repo rules, and tell the child not to delegate or
  commit. Use this command from the child's working directory:

  ```sh
  pi --model openai-codex/gpt-6-luna:low --print --no-session \
    --no-context-files --no-skills --no-prompt-templates --no-extensions \
    --no-mcp --no-approve --tools read,grep,find,ls,bash,edit,write -- "$slice_prompt"
  ```

  For read-only slices use `--tools read,grep,find,ls` instead. If Luna is
  unavailable or the task requires local-only handling, do not delegate;
  continue in slices yourself if permitted and report why.
- Run writable workers outside the user's checkout: create a detached worktree
  for each worker with `git worktree add --detach <path> <slice-base>`.
  Run dependent slices in order and parallelize only independent ones. If the
  worker cannot see needed uncommitted changes or isolation is not available,
  ask a read-only worker for a patch instead of granting shared write access.
- The lead reviews each diff against its slice baseline and checks the count
  with `git diff --numstat <slice-base>`, accounting separately for untracked
  files and flagging binary changes. Split and recheck oversized slices before
  integrating. Review for correctness, run the relevant checks, and leave
  existing user edits untouched. Report each slice's scope, line count, and
  validation. Do not commit or push without authorization.
