---
name: zq-commit
description: Use when asked to write a commit message, or for /zq-commit. Writes the message only.
---

# zq commit

Write the message only: no staging, committing or amending.

## Subject

An imperative summary: "add", "fix", "remove". Match the repo's existing style, including capitalisation; check recent subjects if the user allows `git log`. Add a `type(scope):` prefix only if those subjects use one.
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
