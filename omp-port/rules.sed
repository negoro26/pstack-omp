# Run as `sed -E -i -f omp-port/rules.sed <file>` on every text file of an upstream `pstack/{skills,agents}` export. Port-only.
# One ordered rule per line; the comment above names the Cursor mechanic and its omp counterpart. Order matters in sections 1, 9 and 13.

## 1. Whole-sentence rewrites; must see raw upstream text before any token rule.

# Upstream names Comment Sicko by its lowercase agent id; match before the `subagent_type` token rules.
s#^1\. Spawn `Task` with `subagent_type: "comment-sicko"`\..*$#1. Start one `task` call with one item in `tasks[]` and the required shared `context`. Use the exact discovered `comment-sicko` agent when present; otherwise omit `agent` for the default worker. Resolve the loaded `skill://no-comments` path to its plugin root and put the comment-reviewer role, scope, and absolute `<plugin-root>/agents/comment-sicko.md` pointer in the brief. Pick each subagent's reasoning level for the job, per the Subagents section of the **poteto-mode** skill. Do not restate the reviewer's rules.#
# how/why contracts are one paragraph upstream; omp has no `generalPurpose` agent, so the paragraph goes whole.
s#^Every spawn is a Task subagent with `subagent_type: generalPurpose`.*$#Every delegation uses one `task` call with the required shared `context` and all independent items in `tasks[]`. Resolve exact agent names against the live roster, not configuration keys. Repository explorers use a discovered `scout`; explainers use a discovered explainer or omit `agent` for the default worker with the explainer brief. Each item's `task` is standalone and carries its angle and prompt template. All work is read-only. Models, reasoning, and speed come from agent frontmatter or `task.agentModelOverrides[<exact-name>]`, never per-call model fields or family fallbacks. Overrides cannot create agents.#
s#^Every spawn is `generalPurpose` with `readonly: false`.*$#Use exact discovered investigators and a synthesizer from the live roster. Omit `agent` for the default worker when no matching specialist is loaded. MCP tools are inherited, including by `scout`; choose a worker whose exposed tools cover the assigned evidence source. Carry read-only posture in each brief: no file writes, git mutations, commits, pushes, PRs, or external mutations. There is no task `readonly` field.#
# Inline why role annotations are not model selectors.
s#`model`: the `why investigators` line, default `[^`]+`\.#Use an exact discovered investigator agent; its frontmatter or `task.agentModelOverrides[<exact-name>]` selects the model.#
s#`model`: the `why synthesizer` line, default `[^`]+`\.#Use an exact discovered synthesizer or omit `agent` for the default worker with the synthesizer brief. Its frontmatter or exact override selects the model.#
# Interrogate's call contract and slug table; run before the slug tiers.
s#^Each reviewer gets `subagent_type: generalPurpose`, `readonly: true`, and `model` set to its configured entry,.*$#Each task item uses an exact discovered reviewer agent or omits `agent` for the default worker with the same reviewer brief. Carry read-only posture in the brief, not a `readonly` field. Agent frontmatter or `task.agentModelOverrides[<exact-name>]` selects the model; do not pass `model`. Shared `context` carries the intent and rubric, while each item carries the standalone review task.#
s#^\| Subagent \| Default model \|$#| Reviewer slot | Runtime agent |#
s#^\| Reviewer A \| `[^`]+` \|$#| Reviewer A | discovered reviewer agent or default worker |#
s#^\| Reviewer B \| `[^`]+` \|$#| Reviewer B | independently configured reviewer agent or default worker; report unavailable diversity |#
s#Read the `interrogate reviewers` line in place of `arena runners`\.#Use exact discovered review-capable agents in place of Arena's runners. Each agent's frontmatter or `task.agentModelOverrides[<exact-name>]` selects its model.#
s#Spawn each adversary as `generalPurpose`\.#Use exact discovered review-capable agents, or omit `agent` for the default worker with the adversary brief.#
# Router model paragraph: omp's task item takes no model, only gated `effort`.
s#^\*\*Match the model to the job\.\*\*.*$#**Match the role to the job.** Resolve the required capability against the live agent roster and use that agent's configured reasoning and speed. Pass a per-spawn `effort` only when the live task schema exposes it. When it does, panel seats keep their configured level, any other role goes up one level for the hardest or subtlest work, down one for judgment, and down two or more for routine work, and no role runs above `xhigh`. Verification always runs on the agent the swarm worker role resolves to. Agent frontmatter or `task.agentModelOverrides[<exact-name>]` selects the model. Do not adjust a per-call slug, retry a family default, or change operator configuration to satisfy an example. Report unavailable diversity honestly.#
# Poteto help: install, model defaults, pin UI and guide links; run before the `/skill:<name>` rule, which would rewrite the `/poteto-mode` quoted on their left sides.
s#^1\. Install with `/add-plugin pstack` in chat, or from Customize in the sidebar\.$#1. Install with `/marketplace add negoro26/pstack-omp`, then `/marketplace install pstack@pstack-omp`.#
s#^2\. Run \[`/setup-pstack`\].*$#2. Models need no configuration. Each agent runs on its frontmatter model, then on the chat model. To pick models per agent, follow [Choose models](../omp-mechanics/SKILL.md\#choose-models). Offer once each to generate a verification skill with `/skill:create-verification-skill` and a formal verification skill with `/skill:create-formal-verification-skill`, unless the project already has one.#
s#^- No `~/\.cursor/rules/pstack-models\.mdc` means.*$#- No exact override for a role means its loaded agent frontmatter or the parent chat model selects its model.#
s#When the model rule is missing and it matters,#When required role overrides are missing and model selection matters,#
s#^- Now: give them `/setup-pstack` to type, and answer their question too\.$#- Now: point them to [Choose models](../omp-mechanics/SKILL.md\#choose-models), and answer their question too.#
s#^- Later: answer their question, and add one line saying every role keeps its default model until they run `/setup-pstack`\.$#- Later: answer their question, and say agent frontmatter or parent inheritance remains in effect until they configure exact role overrides.#
s#^If cost is the worry, say where the tokens go and how to spend fewer\..*$#If cost is the worry, explain that extra workers and review panels spend more tokens. To spend fewer, pick a lower effort or cheaper available models per [Choose models](../omp-mechanics/SKILL.md\#choose-models). An agent without a model override uses its frontmatter or inherits the chat model. Never write `auto` or `inherit-parent` as an OMP model selector. Save `/poteto-mode` for work that needs rigor.#
s#Installing changes nothing until the user invokes a skill\. Only `/setup-pstack` loads from the user's words\.#Skills run when invoked or routed. The installed `potetomode` extension provides the session pin commands. The installed `pstackpolicy` extension is active from install and refuses two things: a force-push to the default branch, main, master, or trunk, and deleting the repository. Merges and every other forge action are not gated, because pstack follows upstream's pause list and the operator's prompt is the permission to land.#
s#^Whether `/poteto-mode` stays on depends on how the user starts it:$#Choose whether to invoke the router once or pin it for the session:#
s#^- Enter on `/poteto-mode` attaches.*$#- `/skill:poteto-mode` invokes the router for a task; it does not enable the persistent pin.#
s#^- Option\+Enter on Mac or Alt\+Enter on Windows,.*$#- `/poteto-mode on` pins the router for every turn, `/poteto-mode off` unpins it, and `/poteto-mode status` reports the current pin. These are the installed extension's OMP commands, not Cursor's Custom Mode UI.#
s#^- Cursor's docs list Custom Modes.*$#- The extension registers Alt+Shift+T to toggle the pin when the terminal delivers that key. For print-mode runs use `omp --poteto -p '<task>'`. Do not claim Cursor's platform shortcuts work here.#
s#^Link \[Cursor's skills docs\].*$#Link the installed [OMP README](../../README.md) for pin commands and [runtime mapping](../pstack-omp/SKILL.md) for delegation. Mid-chat, "new task" makes the router match a fresh playbook. Resolve any helper against the live agent roster; use `poteto-agent` only when loaded, otherwise follow the runtime mapping's role and default-worker routing.#
s#a Custom Mode keeps it on#`/poteto-mode on` keeps it pinned#g
s#^\| The mode stopped applying after a few turns \|.*$#| The mode stopped applying after a few turns | Check `/poteto-mode status`. Use `/poteto-mode on` to pin it, or invoke `/skill:poteto-mode` for each task. |#
s#^\| A new model choice had no effect \|.*$#| A new model choice had no effect | Confirm the loaded agent name and its exact `task.agentModelOverrides` entry, then start a new session. An override cannot create an agent. |#
s#^\| Pick a model for each role and a reasoning budget \| \[`/setup-pstack`\]\(\.\./setup-pstack/SKILL\.md\) \|$#| Pick a model for each role and a reasoning budget | [Choose models](../omp-mechanics/SKILL.md\#choose-models) |#
s#^\| A skill didn't load on its own \|.*$#| A skill didn't load on its own | Invoke `/skill:<name>` explicitly or let the router load it. Only skills enabled for model invocation appear in the per-turn index. |#
s#which each get their own machine#which get private worktrees, not separate machines#g
s#^- `/loop` and `/create-skill` are Cursor built-ins\.$#- `/loop` is an OMP runtime command when exposed. Skill authoring uses the [authoring playbook](../poteto-mode/playbooks/authoring-a-skill.md); there is no assumed Cursor `/create-skill` command.#
s#^Without `/poteto-mode`, a phrase such as.*$#Without `/poteto-mode`, the runtime may route a phrase using other enabled skills. Invoke the router explicitly to select pstack's playbook. The Playbooks section of [`poteto-mode`](../poteto-mode/SKILL.md) lists every playbook. [Guide page 6](../../docs/guide/06-verify-and-ship.md) gives upstream workflow examples, not OMP runtime commands.#
# omp has its own plan mode.
s#pstack has no planning skill\. Cursor's Plan Mode works alongside it\.#pstack has no planning skill.#
s#Typing `/principle-<name>` still loads one on demand\.#Typing `/skill:principle-<name>` loads one on demand.#
# Build ships only skills/ and agents/, so relative guide links dangle; point at upstream's public copy.
s#\]\(../../docs/guide/([0-9][0-9]-[a-z-]+\.md)\)#](https://github.com/cursor/plugins/blob/main/pstack/docs/guide/\1)#g
s#The links here point into the installed plugin, which the user may not be able to open, so give the user the file's public copy: `https://github.com/cursor/plugins/blob/main/pstack/` followed by its path\.#Link installed skill and runtime files directly. For a public copy of ported behavior, use `https://github.com/negoro26/pstack-omp/blob/main/plugins/pstack/` followed by the installed plugin-relative path. Guide URLs point to upstream for workflow background only; use this port's README and runtime skills for OMP commands.#
# `omp cleanse` detects and fixes repo-wide, so it is no diagnostic.
s#^- `/deslop`, `control-cli`, and `control-ui` ship in the `cursor-team-kit` plugin\.$#- Prose cleanup uses `skill://unslop`. Diagnostics use the project's documented read-only checks, with LSP diagnostics only when a live server is configured. OMP exposes browser interaction through its eval prelude and CLI interaction through named bash services and `proc://`. Do not run `omp cleanse` as a diagnostic check.#
s#^Other tools can read the skills, because they use the Agent Skills format.*$#The engineering workflows come from upstream. `skill://pstack-omp` maps worker execution and lifecycle to OMP, `skill://omp-mechanics` says how to choose models, and the mode extension preserves the session pin.#

# Cursor reasoning-effort ladder -> omp selector report. Left side must match the pinned upstream sentence exactly.
s#So `small` turns `claude-[a-z0-9.-]+` into `claude-[a-z0-9.-]+`, and `grok-[a-z0-9.-]+` into `grok-[a-z0-9.-]+`\.#So `small` takes the lowest-effort selector in the same family that `omp models` reports, and marks the role as needing a choice when that family offers none.#
# Router prose naming Cursor spawn surfaces, agent defaults or the per-call model paragraph.
s#Starting any agent, whether a Task subagent or a Project worker →#Starting any agent, whether a `task` item or a `vibe_spawn` worker →#
s#^\*\*Use `subagent_type: "poteto-agent"` for any subagent you spawn directly inside a playbook step\.\*\* The chat that receives `/poteto-mode` runs the playbook itself\. Routed workflow skills \(`interrogate`, `swarm`\) set their own `subagent_type`\. Respect it\.$#`poteto-mode` selects the playbook, step order, canonical role, and lifecycle protocol. `skill://pstack-omp` is authoritative for every delegation instruction in this catalog, including imported task-shaped examples. Resolve roles against the live roster; bundled agent names are optional, never mandatory. Use a discovered `poteto-agent` for a subagent you start directly inside a playbook step. The chat that receives `/poteto-mode` runs the playbook itself. Routed workflow skills (`interrogate`, `swarm`) name their own roles. Respect them. Only pass fields exposed by the current tool schema.#
s#^\*\*Defaults for every `Task` call\.\*\* `run_in_background: true`.*Keep honoring its lines, and tell the user once per session to rerun `/setup-pstack`\.$#Batch genuinely independent work when supported. Give each participant a standalone brief and explicit write ownership. The root starts additional participants and independent reviewers; ordinary workers do not start children. Runtime role configuration selects models for every spawn, on any worker surface. Review and design panels default to three runners, each on a different configured model family when the roster supplies one. A role with no override entry runs on its agent's frontmatter model, then on the parent chat model. The bundled `poteto-agent` ships without a model line, so it inherits the parent chat model unless an override binds it. Preserve required independent contexts and report unavailable model diversity honestly. Do not change operator configuration merely to satisfy a skill example.\n\nModel selection belongs to `task.agentModelOverrides` and agent frontmatter, not to routed-skill task fields. The defaults below name capabilities, not slugs.#
# Costliest and default judgment models by product name; slug tiers map them to capabilities.
s#^\*\*Fable [0-9.]+ is an exception\.\*\* It runs outside a panel only when the user named it for this task or two Opus [0-9.]+ xhigh runs of the same brief failed its check\.#**Your strongest judgment model is an exception.** It runs outside a panel only when the user named it for this task or two runs of the same brief on your default judgment model at `xhigh` failed its check.#
# Autonomous run workflow.
s#^\*\*You own the exit condition\. Define done, then drive to it without stopping\.\*\*$#**You own the exit condition. Define done, then drive to it without stopping.** For "going to bed", "run until done", or "continue until X".#
s#^1\. State the exit condition as a checkable predicate before the first iteration \(tests green, repro fixed, all N PRs merged, pixel-diff zero\)\.$#1. State the exit condition as a checkable predicate before the first iteration (tests green, repro fixed, all N PRs merged, pixel-diff zero). A vague goal stalls; a predicate lets you stop.#
s#^4\. Mid-run discoveries( that support the goal)? are yours\..*Keep the predicate as the main drive, and return to it after each side fix\.$#4. Mid-run discoveries that support the goal are yours. Address broken skills, related bugs, flaky verifiers, review noise, tooling failures, orphaned follow-ups, and fixable drift yourself via poteto-mode. Put out-of-band fixes in their own PR. Do not park reversible work for the human or open a user question. Surface only irreversible actions, genuine product or preference calls no experiment can settle, or a real dead end. Keep the predicate as the main drive, and return to it after each side fix.#
s#^5\. Checkpoint every iteration via the \*\*show-me-your-work\*\* skill, a row for what changed and whether the predicate moved\.$#5. Checkpoint every iteration via the **show-me-your-work** skill, a row for what changed and whether the predicate moved. A run with no trail can't be audited or resumed.#
# Model paragraph -> discovered agents and runtime-selected models.
s#Each spawn below names a role line in the `pstack-models\.mdc` rule and a default\. Set `model` to that line's value, or to the default if the rule or the line is missing\. Leave `model` unset when the value is `auto` or `inherit-parent`\. If the Task tool rejects a slug, use the default and say so\. If it rejects the default, use the closest valid slug of the same family from its error message\.#Resolve agents against the live roster. Use an exact preferred agent only when it is present; otherwise follow the workflow's default-worker fallback. Each agent's frontmatter or `task.agentModelOverrides[<exact-name>]` selects its model; the task item has no `model` field.#
# Role bullets carry the agent choice.
s#^- `model`: the `how explorer` line, default `[^`]+`$#- `agent`: an exact discovered scout for repository-only exploration#
s#^- `model`: the `how explainer` line, default `[^`]+`$#- `agent`: an exact discovered explainer only when the live roster has one; otherwise omit `agent` for the default worker. Use the explainer and read-only brief in both cases. An override cannot create an agent.#
s#^- `model`: the `why investigators` line, default `[^`]+`$#- `agent`: an exact discovered full-access worker for every MCP-backed lane. The strict `scout` definition has no MCP grant, so never assign MCP work to it. A repository-only lane may use `scout` only when its file-only grant covers the evidence. Use another discovered worker when the lane needs `git`, `gh`, or other shell tools.#
s#^- `model`: the `why synthesizer` line, default `[^`]+`$#- `agent`: an exact discovered full-access worker for citation spot-checks that call MCP. The strict `scout` definition cannot serve that lane.#
# Cursor role-model defaults name no loaded omp agent.
s#Delegate implementation to a subagent using your configured bug-fix model \(default `[^`]+`\) with a specific scope\.#Delegate implementation to exact discovered writable implementer agents whose frontmatter or `task.agentModelOverrides[<exact-name>]` selects each model. The task item has no `model` field. Prefer distinct configured model families only when the operator's model policy and roster supply them; otherwise keep the exact agents and report weaker model diversity, with a specific scope.#
s#Delegate code-writing to a subagent using your configured feature model \(default `[^`]+`\) with a specific scope#Delegate code-writing to exact discovered writable implementer agents whose frontmatter or `task.agentModelOverrides[<exact-name>]` selects each model. The task item has no `model` field. Prefer distinct configured model families only when the operator's model policy and roster supply them; otherwise keep the exact agents and report weaker model diversity, with a specific scope#
s#Hand the change to a subagent using your configured hillclimb model \(default `[^`]+`\) with a tight scope\.#Hand the change to exact discovered writable implementer agents whose frontmatter or `task.agentModelOverrides[<exact-name>]` selects each model. The task item has no `model` field. Prefer distinct configured model families only when the operator's model policy and roster supply them; otherwise keep the exact agents and report weaker model diversity, with a tight scope.#
s#Delegate implementation to a subagent using your configured perf-issue model \(default `[^`]+`\)\.#Delegate implementation to exact discovered writable implementer agents whose frontmatter or `task.agentModelOverrides[<exact-name>]` selects each model. The task item has no `model` field. Prefer distinct configured model families only when the operator's model policy and roster supply them; otherwise keep the exact agents and report weaker model diversity.#
s#Delegate the mechanical edits to a subagent using your configured refactoring model \(default `[^`]+`\) with a specific scope#Delegate the mechanical edits to exact discovered writable implementer agents whose frontmatter or `task.agentModelOverrides[<exact-name>]` selects each model. The task item has no `model` field. Prefer distinct configured model families only when the operator's model policy and roster supply them; otherwise keep the exact agents and report weaker model diversity, with a specific scope#
# Task fields with no omp wire equivalent.
/^- `subagent_type`: `generalPurpose`$/d
s#^- `readonly`: `true`$#- read-only posture. The brief grants only the tools the discovered agent actually has and forbids writes#
s#^- `readonly`: `false` \(agent mode\)\. \*\*Do not use readonly/Ask mode\.\*\* It strips MCP access, which disables MCP-backed investigators entirely\. Investigators still shouldn't write anything\.$#- read-only posture. The brief grants only the tools the discovered agent actually has and forbids file writes, git state changes, commits, pushes, pull requests, and external mutations#
s#^- `readonly`: `false` \(agent mode\)\. The synthesizer's quality check spot-verifies citations, which can require MCP access\. Readonly/Ask mode strips MCPs and defeats that\.$##
s#Work like a careful, cautious, precise investigator\.#Work like a careful, cautious, precise investigator. This investigation is read-only: do not write files, change git state, commit, push, open pull requests, or mutate any external system. Use only read-only operations exposed by your agent and assigned source.#
# One-item calls keep the batch shape and shared context.
s#Spawn one Task subagent with `subagent_type: generalPurpose` and `readonly: true` that explores and explains in one pass\.#Start one explainer in one `task` call with one item in `tasks[]` and the required shared `context`. Use an exact discovered explainer agent when the live roster has one; otherwise omit `agent` for the default worker. It explores and explains in one pass, and its brief carries read-only posture, since there is no task `readonly` field.#
s#Once all explorers have returned, spawn one Task subagent to synthesize their findings into one explanation:#After all explorers have returned, start the synthesis in one `task` call with one item in `tasks[]` and the required shared `context`, using Step 2b's explainer routing:#
s#Spawn one synthesizer subagent:#Start one synthesizer in one `task` call with one item in `tasks[]`, the required shared `context`, and an exact discovered full-access worker:#
s#Spawn all explorers in a single message,#Start all explorers in one `task` call with the required shared `context` and all independent items in `tasks[]`,#
s#Launch all matching investigators in a single message so they run concurrently\.#Launch all matching investigators in one `task` call with the required shared `context` and all items in `tasks[]` so they run concurrently.#
s#^Launch all reviewers in a single message with the Task tool, one per entry on the `interrogate reviewers` line in `~/\.cursor/rules/pstack-models\.mdc`, labeled Reviewer A, B, and so on to match the entry count\. If the rule or that line is missing, use the table defaults\.$#Launch all reviewers in one `task` call with the required shared `context` and all items in `tasks[]`. Resolve exact discovered reviewer agents from the live roster, one per configured slot, labeled Reviewer A, B, and so on. Omit `agent` for the default worker with the reviewer brief when a specialist is absent. Report unavailable model-family diversity; never invent an agent from an override key.#
# Per-reviewer opening -> one reviewed batch.
s#^Spawn one reviewer per configured model to adversarially review code changes\. Each model gets the same prompt and rubric\.#Use exact discovered reviewer agents, one per configured family, in one `task` call with all items in `tasks[]` and the required shared `context`. Each reviewer gets the same prompt and rubric.#
s#Spawn all N subagents in one message with `run_in_background: true`, each with the task, the path to the shared grounding, its own output path, and instructions to produce both the artifact and a short rationale\.#Spawn all N subagents in one `task` call with all items in `tasks[]` and the required shared `context`, each with the task, the path to the shared grounding, its own output path, and instructions to produce both the artifact and a short rationale.#
s#Spawn all N workers in one message with `subagent_type: generalPurpose`, `environment: "cloud"`, `run_in_background: true`, and the step [0-9]+ model, left unset for `auto` or `inherit-parent`\. Use `environment: "local"` only when the worker needs access to something on the user's computer\.#Start all N workers in one `task` call. Put every item in `tasks[]` and pass the required shared `context`; set `isolated: true` only when the live task schema exposes it and the runtime's isolation settings allow it. Otherwise give each writer an explicit separate worktree or output directory.#
# Old MCP-mode claims.
s#Reviewers need MCP access for context lookups \(tickets, chat threads, observability traces referenced in the transcript\)\. Readonly strips MCPs\.##
s#The synthesizer's quality check includes spot-verifying citations, which can require MCP access\. Readonly strips MCPs\.##
s#there is no task `readonly` field\.  Use#there is no task `readonly` field. Use#
s#The synthesizer returns a structured Accepted / Rejected / Backlog list\.#Pass this explicit `outputSchema` when the live task schema exposes it:\n\n```json\n{"type":"object","required":["Accepted","Rejected","Backlog"],"properties":{"Accepted":{"type":"array","items":{"type":"object","required":["Problem","Proposal","Routing"],"properties":{"Problem":{"type":"string"},"Proposal":{"type":"string"},"Routing":{"type":"string"}}}},"Rejected":{"type":"array","items":{"type":"object","required":["Principle","Reason"],"properties":{"Principle":{"type":"string"},"Reason":{"type":"string"}}}},"Backlog":{"type":"array","items":{"type":"object","required":["Pattern","Hit","Mechanism"],"properties":{"Pattern":{"type":"string"},"Hit":{"type":"string"},"Mechanism":{"type":"string"}}}}}}\n```#
# Model-map sentences; must match raw upstream before slug/path token rules. No wildcard, so a reword goes stale instead of swallowed.
s#^3\. Pick the runners from the `arena runners` line in `~/\.cursor/rules/pstack-models\.mdc`, by default `[^`]+`, `[^`]+`, and `[^`]+`\. An `auto` or `inherit-parent` entry is the parent model, so omit `model` and spawn `generalPurpose`\. If the Task tool rejects a slug, use the nearest valid slug of the same family or drop the seat, keep at least two runners, and say so\. Families go by prefix, and the longest match wins: `claude-fable-\*`, `claude-\*`, and `gemini-\*`, after dropping a leading `cursor-`\. Any other slug's family is its text before the first hyphen\.#3. Pick the runners. Run three by default. Resolve exact discovered agent names and inspect each agent's frontmatter or `task.agentModelOverrides[<exact-name>]`. Prefer distinct configured model families when the roster supplies them; otherwise keep the independent contexts and report weaker model diversity. An agent with no override and no frontmatter model runs on the parent model. If a runner cannot start, drop that seat, keep at least two runners, and say so. A model override cannot create an agent.#
s#After all Phase B candidates complete, spawn one readonly judge from the `arena cross-judge pool` line in `~/\.cursor/rules/pstack-models\.mdc`, by default `[^`]+`, `[^`]+`\. The judge is never from the parent's vendor, and Fable counts as Claude for that check, so use the first entry from another vendor\. An `auto` or `inherit-parent` entry is the parent model\. If you do not know the parent's model, use the first real slug and say that the vendor check did not run\. If the Task tool rejects a slug, use the nearest valid slug of the same family, then the next such entry, or skip the judge, and say so\.#After all Phase B candidates complete, choose an exact discovered judge agent whose configured model is from a different vendor than the parent's. Two model families from one vendor, such as two Claude lines, count as one vendor. An agent with no override and no frontmatter model inherits the parent's model, so it never judges. Start the judge in one `task` call with one item in `tasks[]`, the required shared `context`, and that exact agent name. Its frontmatter or `task.agentModelOverrides[<exact-name>]` selects the model; the task item has no `model` field. The brief carries read-only posture and forbids writes; there is no task `readonly` field. If you do not know the parent's model, choose a judge whose model its frontmatter or exact override sets, and say that the vendor check did not run. If no judge from another vendor can start, skip the judge, and say so.#
s#^- `model`: the configured `interrogate reviewers` entry, or the table default with no configured line\. For an `auto` or `inherit-parent` entry, omit `model` so that reviewer runs on the parent model\.$#- `agent`: an exact discovered reviewer agent name. Its frontmatter or `task.agentModelOverrides[<exact-name>]` selects the model; the task item has no `model` field#
s#If the Task tool rejects a configured entry, run that reviewer on its family's table default and say so\. Families go by prefix: `claude-\*`, and `grok-\*` with `cursor-grok-\*` and `composer-\*`\. A refused `composer-\*` entry runs on Reviewer B's default\. With no family match, use Reviewer A's default\. If it rejects a table default, spawn with the closest equivalent from the valid slugs in its error message \(prefer the same family and reasoning tier\), and open a separate PR to update the default table\. Do not block the review on the slug issue\. Never treat an alias entry as a rejected slug or apply either fallback to it\.#If the requested exact reviewer is absent, use another discovered reviewer with the same brief and report the missing model diversity. A model override cannot create an agent.#
s#^([0-9]+)\. Pick the worker model from the `swarm workers` line in `~/\.cursor/rules/pstack-models\.mdc`\. If the rule or that line is missing, use `[^`]+`\. For `auto` or `inherit-parent`, omit `model` so the workers run on the parent model\. If the Task tool rejects a slug, use the default and say so\. If it rejects the default, use the closest valid slug of the same family from its error message\. For a model race, name each arm's model up front\.#\1. Pick exact discovered agent names. Inspect each agent's frontmatter or `task.agentModelOverrides[<exact-name>]` for its model. A model race needs one loaded agent file and one exact override entry per arm; overrides cannot create agents.#
# Cursor wire fields as tokens: the net for when upstream rewords the sentences above. No omp equivalent, so matching the token is always correct.
s#`subagent_type: "([^"]+)"`#`agent`: `\1`#g
s#`subagent_type`: `([^`]+)`#`agent`: `\1`#g
s#`subagent_type`#`agent`#g
s#subagent_type#agent#g
s#`run_in_background: true`#one `task` call with all items in `tasks[]`#g
s#`readonly: true`#read-only posture carried in the brief#g
s#agent mode \(`readonly: false`\)#full tools per spawn#g
s#`readonly: false`#full tools per spawn#g
s#`readonly`: `true`#read-only posture carried in the brief#g
s#readonly strips MCPs\.#nothing strips MCPs here.#g
# Judges get read posture in the brief, never as a field.
s#Spawn one readonly judge subagent( on that model)?\.#Start one judge in one `task` call with one item in `tasks[]`, the required shared `context`, and a brief that grants read tools only.#
# `model`: the <role> line -> the agent that role names.
s#`model`: the `([^`]+)` line#`agent`: an exact discovered \1 agent#g
s#`model` from the `([^`]+)` line#`agent` from the `task.agentModelOverrides` entry for an exact discovered \1 agent#g
# Single spawn = one call, one item, one shared context.
s#Spawn one investigator per category that has a matching MCP, all in a single message so they run concurrently#Assign one investigator to each category that has a matching MCP, in one `task` call with all items in `tasks[]` and the required shared `context` so they run concurrently#
s#Spawn one synthesizer\.#Start one synthesizer in one `task` call with one item in `tasks[]` and the required shared `context`.#
# Inline selectors in patch context are exact values.
s#Shape: one or two questions with 4-6 options each, `allow_multiple: true` for category questions\.#Shape: one or two questions with 4-6 options each. Put `multi: true` on each category question object.#
# Pseudo-spawns -> real batches or one-item calls.
s#^2\. \*\*Source wave\.\*\* One read-only subagent per feature file, launched concurrently\.#2. **Source wave.** Start one source-review batch in one `task` call with one item per feature file in `tasks[]`, the required shared `context`, and an exact discovered read-only reviewer agent for each item.#
s#^Spawn one investigator per category that has a matching MCP\.#Assign one investigator to each category that has a matching MCP.#
s#An event to watch \(CI, a merge, a ref advancing\) gets a watcher subagent that wakes you on the event,#For an event to watch (CI, a merge, a ref advancing), start one watcher in one `task` call with one item in `tasks[]`, the required shared `context`, and an exact discovered watcher agent; omit `agent` for the default worker with the watcher role when no specialist is discovered. It wakes you on the event,#
s#One subagent per PR, not batched, each a Cursor cloud agent, each exercising the real surface#Start all PR verifiers in one `task` call with all items in `tasks[]` and the required shared `context`; each item uses an exact discovered reviewer agent, or omits `agent` for the default worker with the reviewer role, and requests an isolated subagent. Each verifier exercises the real surface#
# Recall's sweep spawns its own investigators.
s#Spawn one investigator subagent per source, in agent mode because readonly strips MCP access, and ask each#Start one investigator per source in one `task` call with all items in `tasks[]` and the required shared `context`. Each needs its source's MCP tools, which omp task agents inherit, so pick workers that expose them. Ask each#

## 2. Model slugs: capability tiers, then a catch-all.

# xhigh fast slug (Opus-first routing) is the default for code, prose and judgment; must sit above the fast tier, which sits above the judgment tiers.
s#`claude-[a-z]+-[0-9.-]+-xhigh-fast`#your default judgment model#g
# Fast Claude slug, effort mid-token -> fast code capability.
s#`claude-[a-z]+-[0-9.-]+-([a-z]+-)?fast`#your fast code model#g
# Strongest reasoning slug -> judgment capability.
s#`claude-fable-[0-9.-]+(-(thinking-)?[a-z]+)?`#your strongest judgment model#g
# Second reasoning family -> judgment capability.
s#`claude-opus-[0-9.-]+(-(thinking-)?[a-z]+)?`#your strongest judgment model#g
# Instruction-following slug -> instruction-following capability.
s#`gpt-[0-9.]+-sol-[a-z]+`#your strongest instruction-following model#g
# Fast coding slug, optional effort suffix -> fast code capability.
s#`grok-[0-9.]+-([a-z]+-)?fast(-[a-z]+)?`#your fast code model#g
# Same family under the provider prefix.
s#`cursor-grok-[0-9.]+-([a-z]+-)?fast`#your fast code model#g
# Third-vendor panel slug (`gemini-4-neon[-xhigh]`) -> panel capability.
s#`gemini-[0-9.]+-[a-z]+(-[a-z]+)?`#your strongest model from another vendor#g
# Catch-all for unknown slugs; needs two hyphen groups so `gpt-4` survives. omp-port reports what it rewrote.
s#`(claude|gpt|grok|gemini|opus)-[a-z0-9.]+-[a-z0-9.-]+`#your configured model for this role#g

## 3. Remaining task text and generated frontmatter.

# Tool tokens left in rewritten sentences.
s#AskQuestion#ask#g
s#Substituting `generalPurpose` skips that read and drifts\.#Substituting `task` (omp's general-purpose bundled agent) skips that read and drifts.#
# `is_background` is not modelled on omp.
/^is_background: true$/d
# Frontmatter model pin: poteto-agent ships without a model line so it inherits the chat model.
/^model: (claude|gpt|grok|gemini|opus|composer|cursor)-[a-z0-9.-]+$/d
# omp gates nested spawning per agent definition.
/^name: poteto-agent$/a spawns: "*"
# Router and agent must name the omp levers file themselves.
s|^## Non-negotiables$|## Non-negotiables\n\n**Read `skill://omp-mechanics` and `skill://pstack-omp` right after this file.** `pstack-omp` is the sole live task, vibe, eval, and runtime contract. `omp-mechanics` keeps only pstack-specific OMP deltas.|
s#Reads the `poteto-mode` skill's `SKILL.md` in full before any work, including its inline Principles index\.#Reads the `poteto-mode` skill's `SKILL.md` in full before any work, including its inline Principles index, then `skill://omp-mechanics`.#

## 4. Cloud agents -> isolated local subagents.

s#`environment: "cloud"`#`isolated: true`#g
# omp's task tool rejects `cloud_base_branch`; use a worktree on that base.
s#When a worker must start from a non-default pushed branch, pass `cloud_base_branch`\.#When a worker must start from a non-default base, create its `git worktree` on that base first and point the worker at that path.#
s#One Cursor cloud agent#One isolated subagent (`isolated: true`)#g
s#each a Cursor cloud agent#an isolated subagent (`isolated: true`)#g
s#is a Cursor cloud agent#is an isolated subagent (`isolated: true`)#g
# omp's github tool defaults to ready, not draft.
s#Cloud-agent PR tools default to draft, so set `draft: false` on every PR creation call\.#omp's `github` tool opens a ready PR from `op: "pr_create"` unless you pass `draft: true`, so leave that flag off.#
s#Fan out N parallel cloud workers\.#Fan out N parallel workers.#
s#N is total workers, not the cloud concurrency limit\.#N is total workers. `task.maxConcurrency` in `~/.omp/agent/config.yml` caps how many run at once.#
# Prior-run handles are internal URIs.
s#cloud-agent URL#prior agent's `history://<id>` or `agent://<id>`#g
# Local-vs-cloud -> shared checkout vs private worktree.
s#Restacks run in cloud\. A local restack at this scale takes the laptop down\.#Restacks run in an isolated subagent with its own worktree, never in the parent checkout.#
s#a Cursor restart#an omp restart#g
s#cloud agent#isolated subagent#g

## 5. Wake mechanisms -> `/loop`, named bash processes, systemd.

s#Drive a long or stubborn hunt with Cursor's `/loop` command\.#Drive a long or stubborn hunt with omp's `/loop`, which re-submits the same prompt after every yield. State the exit condition as a shell command and pass it as `--until '<cmd>'`, which gates each iteration on that command's exit status.#
s#Pick the wake mechanism using Cursor's `/loop` command \(a built-in, not a pstack skill\)\.#Pick the wake mechanism. In session, omp's `/loop [count|duration] [--while|--until '<cmd>'] [prompt]` re-submits the same prompt after every yield and gates each iteration on a shell command's exit status. A wake that must land out of session runs as a named bash process observed through `proc://`, or under a systemd user timer.#
s#A local root arms each tick as a real terminal `/loop`\. The loop uses a monitored-shell 30-minute sleep and emits an output-notification sentinel\.#A root in session arms each tick with omp's `/loop`, which re-submits the tick prompt after every yield.#
s#A cloud root uses the existing cloud-sleeper wake chain instead\.#A wake that has to land out of session runs as a named bash process observed through `proc://`, or under a systemd user timer instead.#
s#In a local session, a real terminal `/loop`\. In a cloud root, a cloud-sleeper wake chain\.#In session, omp's `/loop`. For a wake that must land out of session, use a named bash process observed through `proc://`, or a systemd user timer.#
# Babysit modes `drive`/`threads-only`/`check` do not exist on omp; watch-pr declares WatchMode "single" | "stack" | "queued-stack".
s#^- Declare the mode in your first line, before any poll\. Modes: `drive` loops to merge-ready, `threads-only` touches only review threads, `check` is one status pass and a report\.$#- Name the watcher invocation in your first line, before any poll. `drive`, `threads-only`, and `check` name no command on this runtime; each is a way to invoke `scripts/watch-pr/watch-pr`. To loop to merge-ready, invoke the watcher bare and let it poll to a terminal verdict. To touch only review threads, stop on the watcher's `BLOCKER` verdict with reason `review-threads` and work only those threads. For one status pass and a report, pass `--status-only`.#
s#status comes from the mode's watcher at#status comes from the watcher at#
s#In `check` mode pass `--status-only`\.#For a single status pass, pass `--status-only`.#
s#\*\*Reply:\*\* the mode, the frontier and its active-forge state#**Reply:** the watcher invocation, the frontier and its active-forge state#
s#Hold the watch under `/loop` in dynamic mode\.#Hold the watch under omp's `/loop` while `loop.mode` is `prompt`, or under a named bash process observed through `proc://` when the wake must land out of session.#
s#`/loop` per component until the diff is zero\.#Hold a named bash process observed through `proc://`, or a systemd timer, per component until the diff is zero.#
s#"/loop until X"#"run until X"#g
# Default goal arming needs an omp fallback preserving the predicate.
s#arm a `/goal` with the full program objective\.#arm a `/goal` with the full program objective. Use `/goal` only if exposed and enabled; otherwise retain the predicate in the durable plan. Do not change global configuration.#g
s#arm a `/goal` with this exact text\.#arm a `/goal` with this exact text. Use `/goal` only if exposed and enabled; otherwise retain the predicate in the durable plan. Do not change global configuration.#

## 6. cursor-team-kit -> omp built-in tools.

# `/deslop` -> `unslop` plus non-mutating repo diagnostics scoped to the diff; never `omp cleanse` (`--all` edits unrelated files). Gate check `runtime unscoped-cleanup` rejects it.
s#the `deslop` skill from the `cursor-team-kit` plugin \(`/deslop`\)#the `unslop` skill (`skill://unslop`) plus non-mutating repository diagnostics scoped to the diff#g
s#Run `/deslop` from `cursor-team-kit` over the diff before commit#Run the `unslop` skill (`skill://unslop`) and non-mutating repository diagnostics scoped to the diff before commit#
# Router commit trigger without the skill wrapper.
s#`/deslop` from the `cursor-team-kit` plugin#the `unslop` skill (`skill://unslop`) plus non-mutating repository diagnostics scoped to the diff#g
s#`/deslop`#the `unslop` skill (`skill://unslop`)#g
# `control-ui`/`control-cli` -> browser, computer, named bash processes.
s#\(`control-cli` or `control-ui` from `cursor-team-kit` as the change demands\)#(`browser` or `computer` for UIs, bash with a unique `name`, a `ready` check, and `proc://` state for CLIs and TUIs, as the change demands)#
s#\(`control-ui` or `control-cli` from `cursor-team-kit` as the change demands\)#(`browser` or `computer` for UIs, bash with a unique `name`, a `ready` check, and `proc://` state for CLIs and TUIs, as the change demands)#
s#Shipping UI / IDE / CLI → `control-ui` or `control-cli` from `cursor-team-kit`\.#Shipping UI / IDE / CLI → the matching control surface. omp provides the levers directly. Bash with a unique `name`, `ready` checks, and `proc://` state drives CLIs and TUIs, the `browser` eval prelude drives browser, Electron, and web UIs over CDP, and the `computer` prelude drives native desktop. Both preludes are code in an `eval` cell and neither is a tool with its own schema.#
s#`control-ui`#the `browser` eval prelude#g
s#`control-cli`#bash with a unique `name`, a `ready` check, and `proc://` state#g
s#`cursor-team-kit`#omp's built-in tools#g
s#cursor-team-kit#omp's built-in tools#g

## 7. create-skill -> pstack's authoring playbook.

# The playbook cannot route to itself; step 1 states the omp path.
s#^1\. Use the \*\*create-skill\*\* skill \(Cursor's built-in for authoring SKILL\.md files\)\.$#1. Write the SKILL.md yourself with `write` or `edit`. omp's `manage_skill` writes only under `~/.omp/agent/managed-skills` and never touches a user-authored skill. Give it YAML frontmatter with `name` matching its directory, a `description` naming what the skill does and when to reach for it, and `disable-model-invocation: true` so it stays out of the per-turn index.#
s#the \*\*create-skill\*\* skill \(Cursor's built-in for authoring SKILL\.md files\)#the **authoring-a-skill** playbook (`playbooks/authoring-a-skill.md`)#g
s#A `create-skill`-style#An `authoring-a-skill`-style#g
s#Cursor's built-in `create-skill` skill#the `authoring-a-skill` playbook#g
s#Cursor's built-in `create-skill`#the `authoring-a-skill` playbook#g
s#`create-skill`'s#the `authoring-a-skill` playbook's#g
s#via create-skill \+ unslop#via the authoring-a-skill playbook + unslop#g
s#`create-skill`#the `authoring-a-skill` playbook#g

## 8. Transcripts -> omp session store.

s#`~/\.cursor/projects/<slug>/agent-transcripts/<uuid>/<uuid>\.jsonl`#the session store, by default `~/.omp/agent/sessions/<encoded-cwd>/<timestamp>_<session-id>.jsonl`#
s#where `<slug>` is the workspace path with the leading slash dropped and each "/" turned into "-" \(so `/Users/you/proj` becomes `Users-you-proj`\)#where `<encoded-cwd>` is the cwd with $HOME stripped and each "/" turned into "-" (so `~/proj` becomes `-proj`)#
s#Every line is one chat message\.#Every line is one JSON object. The first is a fixed-width `type:title` slot, the second a `type:session` header, and the rest messages whose roles are camelCase (`toolResult`, not `tool_result`).#
# No omp prompt names a transcript path; point automate-me at the session-store reference. Runs before the directory token rule.
s#The system prompt names the workspace's `agent-transcripts/` directory\.#Resolve the session transcript tree, by default `~/.omp/agent/sessions/<encoded-cwd>/*.jsonl` with subagent sidecars at `<session-stem>/<AgentId>.jsonl`, through `skill://omp-mechanics/references/session-store-on-omp.md`.#
s#the active workspace's `agent-transcripts/` directory#the session transcript tree `~/.omp/agent/sessions/<encoded-cwd>/*.jsonl`, with subagent sidecars at `<session-stem>/<AgentId>.jsonl`#g
s#the workspace's `agent-transcripts/` directory#the session transcript tree `~/.omp/agent/sessions/<encoded-cwd>/*.jsonl`, with subagent sidecars at `<session-stem>/<AgentId>.jsonl`#g
s#`~/\.cursor/projects/\*/`#sibling `~/.omp/agent/sessions/<other-cwd>/` buckets#g
s#<agent-transcripts>#~/.omp/agent/sessions/<encoded-cwd>#g
# omp writes one transcript layout, not Cursor's three.
s#Three transcript layouts: legacy flat \(`<id>\.jsonl`\), current nested \(`<id>/<id>\.jsonl`\), and subagent \(`<parent>/subagents/<child>\.jsonl`\)\.#One transcript layout. A flat `<timestamp>_<session-id>.jsonl` per session in the bucket, with `<AgentId>.jsonl` sidecars in the sibling directory named for that stem, and one further subdirectory per nesting level whose files carry the full dotted id.#
s#For each candidate, read the first JSONL line and check that `message\.content\[0\]\.text` contains the conversation's opening user prompt\.#The first line of an omp transcript is a fixed-width `type:title` slot and the second a `type:session` header, neither of them a message. For each candidate, scan for the first `type:message` line with `role:user` and check that its text contains the conversation's opening user prompt.#
# Skill roots -> workspace, user and plugin roots.
s#~/\.cursor/skills/#~/.omp/agent/skills/#g
s#\.cursor/skills/#.omp/skills/#g
s#, or plugin-installed paths under `~/\.cursor/plugins/`#, or plugin-installed paths under `~/.omp/plugins/node_modules/`#g
# Project rules glob -> .omp/rules/*.{md,mdc}; glob only, so the pstack-models.mdc rules still see their path.
s#(^|[^~/])\.cursor/rules/\*\*#\1.omp/rules/**#g
# Worktree path -> whatever the local tool manages.
s#misses one that lives at `\.cursor/worktrees/myrepo/x`#misses one that lives at a tool-managed path like `.worktrees/myrepo/x`#
# Pinned-chat sidebar -> live roster plus session store.
s#The pinned and active chats are the real artifact \(principle-prove-it-works\)\. Get that set from the user or sidebar and cross-check every candidate\. The lever has marked `safe` a worktree the user had pinned, so the pinned set wins\.#The live omp sessions are the real artifact (principle-prove-it-works). Get that set from `read history://` plus the session store at `~/.omp/agent/sessions/<encoded-cwd>/`, confirm it with the user, and cross-check every candidate. The lever has marked `safe` a worktree a live session still owned, so the live set wins.#
s#report whether the chat is pinned or ongoing and which worktrees it touches#report whether the session is still live and which worktrees it touches#
s#A pinned chat spawns arena and repro trees into sibling worktrees via background subagents, and those are in use even when their names never hit the sidebar\.#A live session spawns arena and repro trees into sibling worktrees via background subagents, and those are in use even when `read history://` never names them.#
# Enabled MCP servers live in one omp config file.
s#Before spawning investigators, list the available MCPs from the Cursor environment\. Use the available-tools map when present\. Otherwise inspect the `mcps/` directory Cursor exposes for enabled MCP servers\.#Before spawning investigators, list the available MCPs from the session environment. Use the available-tools map when present. Otherwise read `~/.omp/agent/mcp.json` for enabled MCP servers.#
# Bugbot is Cursor-only.
s#^Use this reference when the Babysit playbook \(`\.\./playbooks/babysit\.md`\) handles Bugbot or review-automation comments\.#Use this reference when the Babysit playbook (`../playbooks/babysit.md`) handles Bugbot or review-automation comments. Bugbot is Cursor's hosted review product, so without it this rubric applies to whatever review bot posts on your PRs, including omp's own `security-reviewer`.#
s#`,? in place of the `(arena|architect|swarm|interrogate) reviewers?` line##g
s#the `arena cross-judge pool` line in the `pstack-models\.mdc` rule#an exact discovered judge agent whose configured model differs from the parent's when the roster provides one#g
# Effort-matching step -> the budget the setup skill writes.
s#the role.s line or default#the role's entry in `~/.omp/agent/config.yml`, or its default#g
s#the `swarm workers` model and speed \(your fast code model by default\)#the swarm role's own entry and speed#g
s#the `(architect|arena|swarm|interrogate) runners` line in the `pstack-models\.mdc` rule#the exact discovered runner agents#g
s#the `interrogate reviewers` line in the `pstack-models\.mdc` rule#one exact discovered reviewer agent per configured entry#g
s#the `arena cross-judge pool` line in `~?/?\.cursor/rules/pstack-models\.mdc`#an exact discovered judge agent whose configured model differs from the parent's when the roster provides one, in `~/.omp/agent/config.yml`#g
s#the `(architect|arena|swarm|interrogate) runners` line in `~?/?\.cursor/rules/pstack-models\.mdc`#the exact discovered runner agents in `~/.omp/agent/config.yml`#g
# Last Cursor role labels: keys in a rule file omp lacks.
s#the `how (explorer|explainer)` line#an exact discovered \1 agent in `~/.omp/agent/config.yml`#g
s#one per entry on the `interrogate reviewers` line in `~?/?(\.cursor/rules/pstack-models\.mdc|task\.agentModelOverrides in ~?/?\.omp/agent/config\.yml)`#one per configured entry in `~/.omp/agent/config.yml`#g
s#Set `model` to that line.s value, or to the default if the rule or the line is missing\.#Each discovered agent's frontmatter or `task.agentModelOverrides[<exact-name>]` selects its model; the item has no `model` field.#g
s#Leave `model` unset when the value is `auto` or `inherit-parent`\.#An `auto` or `inherit-parent` entry means the parent chat model, so omit that role from the map.#g
s#the `interrogate reviewers` line in `~?/?\.cursor/rules/pstack-models\.mdc`#one exact discovered reviewer agent per configured entry in `~/.omp/agent/config.yml`#g
s#the `architect runners` line in the `task\.agentModelOverrides` entries in `~/\.omp/agent/config\.yml`#the same exact discovered runner agents Arena uses, with the architect role in each brief, in `~/.omp/agent/config.yml`#g
s#an exact discovered (why investigators|why synthesizer|interrogate reviewers|swarm workers|architect runners|arena runners|arena cross-judge pool|reflect tooling|reflect judgment, divergent, synthesizer) agent#an exact discovered agent filling that role#g
# Single spawn clause appended after the whole sentence; the noun phrase after "spawn one" varies.
s#(Spawn one explainer that explores and explains in one pass, built from `references/explainer-prompt\.md` without the explorer-findings section\.)#\1 Start it in one `task` call with one item in `tasks[]` and the required shared `context`.#
s#(spawn one explainer with `references/explainer-prompt\.md` and every explorer's findings filled in\.)#\1 Start it in one `task` call with one item in `tasks[]` and the required shared `context`.#
s#(\*\*Grade deterministically first, then spawn one blinded judge\*\* from a vendor other than yours, per the \*\*arena\*\* skill's Phase C \(skip the judge when deterministic checks decide the outcome\)\.)#\1 Start it in one `task` call with one item in `tasks[]` and the required shared `context`.#
# Owners start together in one batch.
s#\*\*Spawn one owner per PR, and keep its work#**Spawn one owner per PR, all in one `task` call with one item per PR in `tasks[]` and the required shared `context`, and keep its work#
s#, in place of the .(arena|architect|swarm|interrogate) runners. line#.#g
s#`agent`: an exact discovered (how explorer|how explainer) (agent|line)#`agent`: an exact discovered agent filling that role#g

# Net for Cursor home paths. The model-rule file is named before the general net (omp has no rules directory). The role label is Cursor's key; omp keys by exact agent name, so point at the capability. Runs before the path rules.
s#`~?/?\.cursor/rules/pstack-models\.mdc`#`task.agentModelOverrides` in `~/.omp/agent/config.yml`#g
# The same file named without a path.
s#the `pstack-models\.mdc` rule#the `task.agentModelOverrides` entries in `~/.omp/agent/config.yml`#g
s#~/\.cursor/#~/.omp/#g
# The built plugin carries its version only in `package.json`.
s#`\.cursor-plugin/plugin\.json`#`package.json` beside its `skills/` directory#g

## 9. Install paths. Order matters: trunk-read rewrites run before the generic pstack/skills/ rewrite, which is guarded against re-matching its output.

s#re-read this playbook from trunk with `git show origin/main:pstack/#re-read this playbook from its install path, `~/.omp/plugins/node_modules/pstack/#g
s#Re-read the execution playbook from trunk and the armed /goal#Re-read the execution playbook from its install path and the armed /goal#g
s#`git show origin/main:pstack/#`~/.omp/plugins/node_modules/pstack/#g
s#([^/])pstack/skills/#\1~/.omp/plugins/node_modules/pstack/skills/#g
# Cursor npm scope -> the port's scope.
s#@cursor-skill/#@omp-skill/#g
# omp carries `globs` as metadata only.
s#^paths: \[#globs: [#
# Wrong tool names in subagent prompt templates make the lens find no calls; patterns carry context to avoid matching the English verb.
s#- `Read` tool calls against any#- `read` calls against any#
s#- `Task` prompts that name a skill path#- `task` calls whose brief names a skill path#
s#Use Glob to find directories and files, Grep to find key symbols, Read to understand#Use `glob` to find directories and files, `grep` to find key symbols, `read` to understand#
s#Use Read, Grep, and Glob as needed\.#Use `read`, `grep`, and `glob` as needed.#
# setup-pstack is excluded; these nets catch reworded lines ahead of the /skill:<name> rule.
s#\[`/setup-pstack`\]#[Choose models]#g
s#\.\./setup-pstack/SKILL\.md#../omp-mechanics/SKILL.md\#choose-models#g
s#`/setup-pstack`#the Choose models section of `skill://omp-mechanics`#g
# omp registers /skill:<name>; a bare /how is no command, and `disable-model-invocation: true` hides the skill from the index.
s#(^|[ (`"])/(@skill-names@)([^A-Za-z0-9_/-]|$)#\1/skill:\2\3#g
# One PASS/ISSUES/BLOCKED verdict vocabulary across pstack-omp, swarm and shipping.
s#posts `PASS`, `PASS\+NOTES`, or `FAIL` on that PR\.#posts `PASS`, `ISSUES`, or `BLOCKED`, the three verdicts `skill://pstack-omp` and **swarm** use, on that PR. Notes ride on a `PASS` rather than forming a fourth verdict, so a passing run with observations is still a pass.#
s#stop at the first one without `PASS` or `PASS\+NOTES`\.#stop at the first one whose verdict is not `PASS`.#
# Cursor help names another harness's install commands and an adapter the port does not ship.
s#^pstack is built for Cursor, and it also installs in Claude Code with .*a one-line note\.$#pstack installs in omp with `/marketplace add negoro26/pstack-omp`, then `/marketplace install pstack@pstack-omp`. Invoke skills as `/skill:<name>`, such as `/skill:poteto-mode`. Read `skill://pstack-omp` for the live task and runtime contract and `skill://omp-mechanics` for pstack-specific OMP differences.#

## 10. Policy text is never rewritten here.

# Leftover Cursor mode vocabulary.
s#\*\*You own the merge frontier\. Declare a mode, clear one PR at a time, stop where the human's call begins\.\*\*#**You own the merge frontier. Name the watcher invocation, clear one PR at a time, stop where the human's call begins.**#

## 11. Residual accuracy fixes: sentences wrong or contradictory after the port.

## 12. Graphite: no sentence may make `gt` mandatory.

s#- Workers never rebase and never run `gt`\.#- Workers never rebase and never touch stack topology.#


## 12. Per-file audit findings: sentences wrong on omp that survived the rewrite.

# `cursor location` has no omp equivalent; omp has no editor-state primitive.
s#open files, recent edits, cursor location, what was just discussed#open files, recent edits, what was just discussed#

# A subagent's `tools:` list does not remove MCP tools or server instructions (omp://system-prompt-customization.md).
s#The strict `scout` definition has no MCP grant, so never assign MCP work to it\.#The strict `scout` definition has no write tools, so keep it off any lane that must edit. Its MCP tools are inherited: a task agent's `tools:` list does not remove them.#
s#an exact discovered full-access worker for citation spot-checks that call MCP\. The strict `scout` definition cannot serve that lane\.#an exact discovered full-access worker for citation spot-checks that call MCP. `scout` inherits MCP tools and can serve that lane, but it cannot write.#
# `subagents/` is a Cursor layout level; omp's third level is `<session-stem>/<AgentId>/<AgentId>.<Step>.jsonl`.
s#/\*/subagents/\*\.jsonl#/*/*/*.jsonl#

# No omp prompt names the transcript tree; `history://<id>` is the documented surface.
s#the system prompt names (the|this) path#`history://<id>` is the documented surface#

# omp discovers skills one level under the root; nested skills never register.

## 13. `Task` -> `task`. Last on purpose: sentence rules quote the capitalised form, so this net only sees unclaimed text. Gate check `cursor tool names` fails on a surviving `Task`.

s#`Task`#`task`#g
s#the Task tool#the `task` tool#g
s#every Task spawn#every `task` spawn#g
s#then suggests a bucket\. The transcript scan is slow, so background it\.#then suggests a bucket. `hold-unpushed` means the worktree holds commits that exist nowhere else (ahead of its remote, no remote branch, or detached and not on the base, and HEAD is not the head of one of its PRs); push them or get a decision before anything else. A closed-but-unmerged PR is not evidence the work is safe. A `LAST_CHAT` of `?` means the omp session store could not be read, so the row holds at `verify-recent-chat`. The transcript scan is slow, so background it.#
s#`wip:N` is N tracked uncommitted edits\. Show the diff and get a decision first, since removing a clean worktree is recoverable from its branch but uncommitted work is gone\. `scratch:N` is untracked throwaway, safe to drop, but name the files\.#`wip:N` counts tracked, untracked, and ignored paths. For each candidate, run `git -C <worktree> status --porcelain=v1 --untracked-files=all --ignored=matching`; show diffs for tracked edits and list untracked and ignored paths without opening their contents, and get a decision first, since removing a clean worktree is recoverable from its branch but none of those files are. Never treat untracked or ignored files as disposable scratch.#
s#Per path, `git worktree remove --force <path>`\. If the dir survives on ignored build artifacts, `rm -rf` it, then `git worktree prune`\.#Re-run the step 4 status preflight immediately before removal, then per path `git worktree remove <path>`, which can still delete ignored-only files, so it is not a preservation check. If Git refuses, stop and retain the worktree; never `rm -rf` it or `git worktree prune` to bypass the refusal.#
