# :trident: Shell

_A collection of tools I use for development work._

- These tools should be lightweight, my work focus is on
  developing software that solves problems.
- This setup was created with a spartan mindset driving it.
  Constraints enforce deeper engagement.
- Fast editing matters more to me than deep language support. Every pause to
  work around a tool risks breaking my train of thought, especially when I'm
  several layers into a problem.
- To get started, download this repo and run `./bin/reload`. This supports Mac OS
  and Arch Linux. This symlinks all the bin/config files so you can run
  `reload` in future.

A key principle that underlies this setup is, prefer operational reliability >
automation. A good example here is preferring `:!test-this` > `:make test-this`
which would collect the test script output and populate a quickfix window.
Rather than maintain the quickfix format, it is simpler to just read and
remember the important part of the output and fuzzy find/navigate myself.

Another key principle is _focus_ brought by having workflows with a singular
purpose.

## Shell Reference

- `find . | grep org$ | xargs -o vi` opens a bunch of files in vim (you can
  flick through them with `:next`). `-o` is the key ingredient here which
  reconnects Vim's stdin back to the terminal.

## Devtools Reference

- Settings (cog icon) => Preferences => Elements => Rulers on hover


## Languages supported

1. Zig (still learning but active primary language)
2. Javascript/Typescript
3. Python
4. Bash (yes bash is considered a first-class language)
5. Go (actively used)
6. Java (there is always a Java service somewhere)

### Retired Languages

- Clojure (7 years) - lisps in general have very sharp trade offs, they tend to
  be extremely good for some things and extremely poor for others.
- Ruby (5 years) - python is a more useful scripting language.

## Navigation

- `go` or `gO` give you a fuzzy selection for function/struct/type definitions
  in the current file or codebase.

- `:grep` will grep and populate the results in a quickfix list. Remember to use `%` for the current file and `-r` and `.` if you want to do a project wide search.

- `:grep` inside vim is super useful, i.e `:grep TODO %` to list and move between all TODOs in the current file.

- `tv` runs tree and less together to give a view of the current project
  filesystem.
- `C-;` in Vim opens and toggles Netrw for a similar filesystem view but this
  isn't fully expanded. Still it's good to navigate smaller areas.

## Deeper Detail & Reasoning

### Fast feedback loops

A REPL is useful for testing ideas and exploring unfamiliar libraries, but the
important thing is getting feedback quickly. Running the current file in Vim,
a fast test suite (Go or JUnit, for example), or a small Bash script can serve
the same purpose without maintaining mutable REPL state. Tests and scripts also
leave behind a reusable record of what worked.

### Keep tmux focused

Bash starts in tmux so agents and other long-running work can keep running. The
working view is one window with at most two panes: `M-o` splits it or switches
between panes. `M-i` toggles zoom on the current pane: the other pane stays in
the window and keeps running, but is out of view while zoomed. With only one
pane, `M-i` does nothing.
Avoid accumulating windows and panes just because tmux makes it easy; keep the
work you're doing in view.

### Editors

- Despite Emacs offering many alluring reasons to choose it (mainly org-mode
  being the killer application), Vim is the choice I keep coming back to:
  - Very portable (available everywhere) and very compatible (no meta/special
    keys that sometimes do not work with terminal emulators).
  - The most important thing here is relying on tools that don't break.

### Vim syntax not working? Typescript slow?

I recently removed some old lines that I am not sure are needed anymore:

```
autocmd BufEnter * :syntax sync fromstart " syntax highlights from the beginning
of the file, sometimes syntax would be broken without it.
set re=2 " forces newer NFA syntax engine
```
