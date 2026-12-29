---
name: omp-mechanics
description: OMP notes for specific pstack workflows, such as LSP, debugging, model choice, and transcripts. Read the matching section when a workflow needs it; use `skill://pstack-omp` for delegation.
disable-model-invocation: true
---

# OMP mechanics

Delegation lives in `skill://pstack-omp`. Read only the section your workflow needs.

## Code intelligence and debugging

- `lsp` and `debug` exist only when the session exposes them. Without them, use project search, the project's own checks, and logging.
- Bug fix: narrow a suspect value with `lsp` actions `definition` and `references` before runtime evidence. When program state is unclear, use `debug` before custom logging.
- Feature: run `lsp` action `diagnostics` on named files alongside the project's typecheck and lint. A server failure is not a clean result.
- Refactoring: inventory with `references`, edit with `rename`, move modules with `rename_file`, then run `diagnostics`. Search prose and string literals separately.
- TypeScript: OMP does not attach a skill from `globs`. Read `skill://typescript-best-practices` before editing a `.ts` or `.tsx` file.

## Multi-phase plans

The playbook ships no checker script. The plan file is the deliverable. Each live box names the tool that drives the running app. Use the `browser` or `computer` eval prelude for a UI, and a named bash process with a `ready` check for a CLI or TUI.

## Choose models

pstack needs no model configuration. An agent with no override runs on its frontmatter model, then on the parent session's model, which `/model` selects.

To choose a model for an agent, add an entry under `task.agentModelOverrides` in `~/.omp/agent/config.yml`. The key is the exact agent name from the live roster. The value is a selector from `omp models --json`, or `@<alias>` for an alias defined under `modelRoles`. Either can carry an effort suffix the model supports, such as `<selector>:high`. `auto` and `inherit-parent` are not values. omp does not check an entry when it stores it, so a bad value fails at spawn. Entries apply to new sessions and cannot create an agent.

A panel in `arena` or `interrogate` is a second opinion only when its agents resolve to different model families. Check the resolved models before you trust its verdict. If only one family is available, keep the independent contexts and report the weaker diversity.

## Transcripts

Before reading session transcripts, read `references/session-store-on-omp.md` for the root, the bucket names, and the format.

## Upstream text that does not apply

- The `poteto-mode` warning about Cursor's built-in `babysit` skill.
- `make-bot-ui` relies on a Grok Bot webhook routine that OMP does not have. Read `references/make-bot-ui-on-omp.md` first, and do not create a routine.
- `bugbot-triage` does apply, to OMP's security reviewer and other review comments.
- `worktree-cleanup` is stricter here. It uses plain `git worktree remove`, keeps a worktree git refuses to remove, and never uses `--force`, `rm -rf`, or `git worktree prune`.
