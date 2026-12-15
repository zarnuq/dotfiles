---
name: zq-commit
description: Use whenever a commit message is needed, including for a commit the user approved, or for /zq-commit. Writes the message only.
---

# zq commit

Write the message only: no staging, committing or amending.

Write from what will actually be committed: `git diff --cached`, or `git diff` plus `git status -s` if nothing is staged. List untracked files a `git add .` (the `gac` alias) would sweep in, so the user can drop them first.

## Subject

An imperative summary: "add", "fix", "remove". Check recent subjects with `git log` and match their capitalisation. Add a `type(scope):` prefix only if those subjects use one.
- 50 characters if you can, 72 at most, no trailing period.

## Body

Skip it when the subject says everything. Add one for a non-obvious why, a breaking change, a migration note or a linked issue. Wrap at 72, use `-` bullets, and put `Closes #42` / `Refs #17` at the end.

Always write a body for breaking changes, security fixes, data migrations and reverts. Future debuggers need it.

## Never

"This commit…", "I", "we", "now", restating the file name the scope already gives, or emoji unless the repo uses them. Add an AI-attribution trailer only when the user's instructions or the session's attribution rules ask for one.

## Output

The message in a code block, ready to paste.

```
fix OSD timer firing after hide

The timer kept its last interval after the OSD hid, so a second
volume key within 2s re-hid the new OSD immediately.
```
