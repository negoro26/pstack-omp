---
name: pstack-omp
description: "Translate poteto-mode roles and lifecycle protocols to OMP's task or vibe tools. Use for pstack delegation, standalone briefs, panels, owners, and watchers."
---

# pstack on OMP

This skill governs every delegation in the pstack skills. It overrides their `task` examples, but never a playbook's verification or safety gate. Pass only the fields your session's tool schemas expose, and name only agents in the live roster.

## Which tools you have

- If you have `task`, use the task contract.
- If you have only `vibe_*`, use the vibe contract. Do not try to escape the director's restrictions.
- If you have neither, do bounded work yourself. If the step needs an independent context, report it blocked. Never present one session as a panel.

## Roles

| Role | Agent, if listed | Vibe tier | Posture |
|---|---|---|---|
| explorer, watcher | `scout` | fast | Read-only |
| reviewer, synthesizer | `reviewer` | good | Verdict on frozen evidence, no edits |
| security reviewer | `security-reviewer` | good | Read-only, separate from ordinary review |
| mechanical | `sonic` | fast | Every edit already spelled out |
| implementer, owner | `poteto-agent` | good | Writes only its owned paths |
| planner, designer, researcher | default worker | good | Named in the brief |

When the agent is not listed, omit `agent` and put the role in the brief. For `poteto-agent` or `comment-sicko`, also give the absolute path of its file under the plugin's `agents/`.

## Brief

A child sees none of this conversation. Every brief states:

- **Target:** outcome, role, checkout, writable and forbidden paths, output artifact.
- **Change:** source pointers, settled decisions, constraints, base SHA.
- **Acceptance:** done predicates, commands it may run, stop conditions, and the exact report shape.

Put shared material in `context`, or a large payload in `local://<name>.md`, which children can read. A read-only brief is not a sandbox, so state the write ban.

## Results

By default a child's final message is its result, so ask for the report there. A child has the `yield` tool only when `task.structured` is on or its agent file sets `structured: true`. Do not name `yield` in any other brief.

A judge, reviewer, or verifier returns a verdict line first, then its evidence. When code must parse the verdict, spawn with eval `agent(..., schema=...)`, which always validates, or pass `outputSchema` if `task` exposes it.

Results auto-deliver. Full output is at `agent://<id>`, a nested child's at `agent://<id>.<child>`, the transcript at `history://<id>`. A finished worker is not an accepted artifact: read the diff and evidence yourself.

## Task contract

- Start all independent participants in one `tasks[]` call, each with a unique `name`. For a panel, set `wake: "all"` so the results arrive together.
- `solutionSpace` is required: one line on whether the fix is given or which causes and designs remain open.
- Agent frontmatter or `task.agentModelOverrides` selects the model. Pass `model` only if the schema exposes it, with a listed value, and not for an agent that has an override. Claim model diversity only from the resolved models.
- Concurrent writers get disjoint paths, `isolated: true` if exposed, or their own worktrees. Never switch branches in a shared checkout.
- Workers do not run shared formatters, linters, or project-wide suites unless the brief assigns it. Do not validate while a sibling is still editing.
- Steer or revive a worker with a write to `agent://<id>`, and cancel it with a write to `proc://<id>/kill`. Call `wait` only when nothing else is left to do.

**A subagent cannot spawn by default.** When a step needs a spawn and you have no `task`, message your parent with the step, branch, and scope. The parent runs it and returns the result. If you cannot message, put the step in your final message. Do not do an independent review yourself.

Defaults, which the operator may have changed:

- `task.maxRecursionDepth` = `1`. Only the top session spawns. `-1` removes the limit.
- `task.structured` = `false`, `task.perCallModel` = `off`, `task.enableEffort` = `false`, and `task.isolation.enabled` = `false`. Each one hides its fields.
- `task.batch` = `true`. When it is off, each call spawns one worker and has no `context`.
- `task.softRequestBudget` = `200`. The worker gets a wrap-up notice there and is stopped at 1.5 times that. `scout` and `sonic` have a budget of 100, so split long work.
- `task.maxConcurrency` = `32`. Extra spawns queue.
- `task.capEffortAtParent` = `true`. No worker thinks harder than its parent.

## Vibe contract

Put the role and checkout in the `vibe_spawn` prompt. Workers share one checkout unless you arrange worktrees. `vibe_wait` returns on the first settled worker, so account for each one. Use one worker per coupled workstream and `vibe_send` for its next phase. Verify in a separate worker, then read the touched files yourself.

## Eval and processes

- `workpool()` serves a long item stream. The first full drain closes it, so push the whole batch while it is active.
- For a yes/no or category question that each item's text alone can answer, use eval `judge_batch()`, not workers, and check `failed()`.
- `browser` and `computer` are eval preludes. Observe again after every navigation or UI change.
- A server or other long-running process is a `bash` call with a unique `name` and a `ready` condition. Read `proc://<name>`, and stop it with a write to `proc://<name>/kill`. After a readiness timeout, read the log before calling it a failure.

## Lifecycles

- **Panel.** Freeze the candidates before reviewers start, and the reviews before synthesis. Account for each missing participant. The root decides, and agreement between reviewers is not proof.
- **Owner.** One worker keeps one unit and its checkout. Verify each phase before you authorize the next. Never give one branch two owners.
- **Watcher.** It watches one head for one predicate under a time limit, reports one event, and finishes. It never fixes or merges. A changed head needs a new watcher.

The root keeps the user conversation, scope, integration, and acceptance. A step a playbook gives an owner stays with that owner. A new commit, rebase, or patch voids earlier evidence unless the Shipping playbook's patch-id rule carries it. Report PASS, ISSUES, or BLOCKED with the head, commands run, results, and gaps.
