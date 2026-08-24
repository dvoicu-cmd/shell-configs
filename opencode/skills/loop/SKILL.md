---
name: loop
description: Use ONLY when the user explicitly asks for the loop skill, says "run the writer-verifier loop", or invokes "/loop" with a task. Coordinates asynchronous writer and verifier subagents until the work is accepted.
compatibility: OpenCode 1.18.4+; asynchronous mode requires OPENCODE_EXPERIMENTAL_BACKGROUND_SUBAGENTS=true
metadata:
  agents: "writer,verifier"
  invocation: "explicit-only"
---

# Writer-Verifier Loop

Use this workflow only after the user explicitly requests it. Do not infer it from an ordinary implementation or review request.

## Runtime Requirements

- The primary agent is the coordinator and owns both queues. Subagents do not communicate directly.
- Use `writer` for implementation and `verifier` for independent checking.
- Use `background: true` for every loop task when the Task tool exposes that parameter.
- True background execution requires starting OpenCode with:

  ```sh
  OPENCODE_EXPERIMENTAL_BACKGROUND_SUBAGENTS=true opencode
  ```

- If background mode is unavailable, do not claim the loop is asynchronous. Ask whether the user wants to restart with the flag or explicitly accept a foreground run.
- Never poll, sleep, or duplicate background work. OpenCode injects each result when it finishes.
- Do not launch writer and verifier concurrently for the same work item. Independent work items may run concurrently only when they do not touch overlapping files or concerns.

## Queue State

Track these logical queues in the parent session:

- `writer_queue`: new work or verifier revisions waiting for a writer.
- `verifier_queue`: completed writer work waiting for verification.
- `in_flight`: background tasks keyed by work-item ID and role.
- `passed`: work items accepted by a verifier.

Each work item records its goal, acceptance criteria, relevant paths, iteration count, writer task ID, verifier task ID, and latest result. Use the todo tool when available; otherwise keep a concise ledger in the conversation. Do not create a state file in the user's project.

## Workflow

1. Restate the goal as testable acceptance criteria. Ask one focused question if a critical requirement is missing.
2. Split the goal only into independently verifiable work items. Seed `writer_queue` and set each iteration to 1.
3. Dispatch ready writer items. Launch independent items together; otherwise launch one writer and wait for its injected result. The writer prompt must include the full goal, acceptance criteria, relevant context, required tests, and expected report format.
4. Save each returned writer task ID. Move the item to `verifier_queue` and launch `verifier` with the acceptance criteria, complete writer report, relevant paths, and required checks.
5. Require the verifier to return exactly one verdict:
   - `VERDICT: PASS` with checks performed and evidence.
   - `VERDICT: REVISE` with ordered findings and required actions.
   - `VERDICT: BLOCKED` with the missing information or environmental blocker.
6. On `PASS`, move the item to `passed`.
7. On `REVISE`, increment the iteration and resume the same writer session using its `task_id`. Include the complete verifier report and require every finding to be addressed. When the writer finishes, resume the same verifier session using its `task_id` for another check.
8. On `BLOCKED`, stop that work item, resolve the blocker with the user, and then resume the appropriate existing task. Do not guess around a blocker.
9. When all individual items pass, run one final verifier pass over the integrated result if more than one item changed related behavior.
10. Finish only when `writer_queue`, `verifier_queue`, and `in_flight` are empty and every work item has `PASS`.

## Safety And Termination

- Limit each work item to six writer-verifier cycles. Ask the user before continuing beyond that limit.
- Stop early if the same material finding survives two revisions or neither agent makes progress.
- Treat permission denial, failed tests that cannot run, and unavailable dependencies as blockers, not passes.
- The verifier must remain read-only. It may run tests and inspection commands but must never edit files.
- The writer must not declare its own work verified; only a verifier `PASS` closes an item.
- Relay results through the parent coordinator. Do not increase subagent nesting depth or create recursive writer-to-verifier task calls.

## Completion Report

Report the implemented goal, work items completed, review-cycle count, files changed, tests run, verifier evidence, and any remaining risks.
