---
name: zq-review
description: Use when asked to review a diff, PR, branch or file, or to check work before calling it done. Also when someone else's review comes back and has to be answered, for a whole-repo bloat audit ("what can I delete"), or to list the `zq:` shortcut markers ("zq debt").
---

# zq review

Review the change, not the author. One line per finding: location, problem, fix. The best outcome is a shorter diff that does the same job.

## Getting the diff

Use what the user hands over (a pasted diff, a file, a PR number).

## Two passes, one list

1. **Correctness.** Broken behaviour, missed callers, unhandled failure paths, security holes, races. Grep every caller of a changed function before trusting the diff.
2. **Complexity.** What can be deleted or replaced: reinvented stdlib, an unneeded dependency, an abstraction with one user, config nobody sets, code a few files over already does.

## Format

`<file>:L<line>: <tag> <problem>. <fix>.` Leave out the file for a single-file review.

| Tag | For |
|---|---|
| `bug:` | will break: wrong result, crash, data loss |
| `risk:` | works but fragile: race, missing guard, swallowed error |
| `sec:` | security issue. Write it as a full paragraph: what is exposed, how, and the fix |
| `delete:` | dead code, unused flexibility, speculative feature. Replacement: nothing |
| `stdlib:` | hand-rolled thing the stdlib ships. Name the function |
| `native:` | code or a dependency doing what the platform does. Name the feature |
| `reuse:` | duplicates a helper already in this repo. Name the path |
| `yagni:` | one-implementation interface, one-caller layer, unread config |
| `shrink:` | same logic, fewer lines. Show the shorter form |
| `nit:` | style or naming the author may ignore |
| `q:` | a real question, not a disguised suggestion |

Examples:
- `L42: bug: user is null when .find() misses. Guard before .email.`
- `L12-38: stdlib: 27-line slug builder. re.sub plus str.lower, 2 lines.`
- `api.py:L88: yagni: BaseRepository with one subclass. Inline it until a second exists.`

Order findings `sec`, `bug`, `risk`, then the cuts by size, then `nit`/`q`. End with `net: -<N> lines possible.` Nothing found: `Lean and correct. Ship.`

Never flag the one runnable check (an assert self-test or a single test file) as bloat. That's the minimum, not excess.

Exact line numbers and symbol names in backticks. No praise, no hedging, no restating what a line does. A fix the author can't act on ("consider refactoring") isn't a fix.

Reviews only: it applies nothing unless asked.

For multi-file work you made yourself in this session, use a fresh reviewer: the `zq-reviewer` subagent (or `general-purpose` where it doesn't exist) given only the diff (or the changed paths and line ranges) and the requirements, never the session history, so it judges the work rather than your reasoning.

When the change touches security, data integrity, concurrency, sessions or money, or when the user asks for a harsh or adversarial review, also run `zq-critic` with the same brief. It tries to break the change and backs each finding with a repro it ran. Don't use it on routine diffs: it runs on Opus at high effort.

## Whole tree

**Audit** ("what can I delete"): run the complexity pass over the whole tree, report only, same line format and `net:` line. Before a `delete:`, `rg` the symbol across the tree, tests, fixtures and string or dynamic references (`getattr`, config keys); found anywhere means not dead. Nothing to cut: `Lean already. Ship.` Correctness, security and performance are out of scope: note any you trip over in one line and suggest a review pass.

**Debt** ("zq debt", "what was left for later"): list every deliberate shortcut marker.

```
rg -n --hidden -g '!.git' '(#|//|/\*|--|;) ?zq:' .
```

One row per marker, grouped by file: `<file>:<line>: <what was simplified>. ceiling: <limit>. upgrade: <trigger>.` A marker with no upgrade trigger gets a `no-trigger` tag: those rot. End with `<N> markers, <M> no-trigger.` None found: `No zq debt.`

## When review comes back to you

1. Read all of it before changing anything.
2. Check each item against the code. Reviewers miss context too.
3. A suggestion to "do it properly" for something nothing calls: grep for callers, and if there are none, propose deleting it instead.
4. Wrong for this codebase: push back with the code or test that shows why.
5. Fix in order: security and breakage first, quick fixes next, restructuring last. Run the check after each.

No "great point" or "you're absolutely right". State what changes, or why it doesn't.
