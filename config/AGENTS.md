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

- Do not add to the README.md or documentation unless you are told to do so or
  unless the changes you've made have invalidated current documentation in the
  codebase.
