---
name: zq-plan
description: Use when asked to plan, design, brainstorm, or execute an agreed plan, or when a material design decision is open.
---

# zq plan

When asked to execute an agreed plan, start with the first unfinished step and its check. Keep prior decisions and acceptance criteria through follow-ups such as “next” or “continue.”

## Planning

Read the named references, relevant code and earlier decisions first. Choose reversible defaults yourself. If an unresolved choice changes the implementation materially or risks substantial rework, ask once, bundling the decisions and your recommendation. Compare options only when their trade-offs change the choice.

Keep the plan in chat unless the user requests a file. Identify the files involved, the work in order, and an observable check for each result. A request for planning alone ends with the plan. A clear request to build proceeds directly to execution within the user's approval rules.

## Execution

Work through the steps and run their checks. Diagnose failures with `zq-debug`. Adapt implementation details within the agreed scope and report consequential deviations. Ask before expanding scope or taking an action that requires approval. Finish with the appropriate end-to-end check and review.
