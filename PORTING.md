# porting

`plugins/pstack/skills` and `plugins/pstack/agents` are a build of upstream `cursor/plugins/pstack` at the sha in `omp-port/UPSTREAM`: `omp-port/rules.sed`, then `omp-port/patches/`, then the paths in `omp-port/owned.txt`. `omp-port/check-port.sh` rebuilds it and fails on any difference. Its output names what broke.

```bash
bash omp-port/sync-upstream.sh check     # upstream commits since the pin
bash omp-port/sync-upstream.sh [<sha>]   # sync to <sha>, default newest
bash omp-port/sync-upstream.sh rebuild   # rebuild the pin after editing omp-port/
bash omp-port/check-port.sh              # the gate
```

## rules

- a hand edit under the tree is deleted by the next build. put it in `rules.sed`, a patch, or an owned path.
- a token or field name goes in `rules.sed`. port prose goes in an owned skill. a patch is for code only, because upstream rewrites prose constantly and a prose patch breaks every sync. write it against post-rules text.
- when upstream merges what a patch carries, delete those hunks. an add-only hunk can apply twice.
- an owned path never conflicts with upstream, so `owned drift` and the `shadowed` lines of `check` are the only signal it moved.
- a sync killed partway finishes by rerunning it with the same target.
- raise `omp-port/RELEASE` by one for any change to `plugins/pstack` or `.omp-plugin` that keeps the pin, then `rebuild`. omp upgrades only when the version ranks higher, and `+build` or `-pre` suffixes don't, so the revision folds into the patch number as `Z*100 + r`.
- `pstack/plugin.json` is not carried. it makes omp's `agent-plugins` provider claim the package and skip most skills.

## ci

the bot merges with `github.token`. that starts no `push` run, and its PR's own `pull_request` run is held until someone with write access approves it, which blocks the `main` ruleset. so `upstream-sync` dispatches `gate.yml` on the sync branch (checks `gate`, `smoke`, `statechart`, as the ruleset requires), approves its own held run, then merges. #62 proved the token may approve. a red build, gate, or merge leaves the PR open for a human, and later syncs wait on it. rebase merges are off because `release version` compares `main` against its first parent.

## What omp can actually stop

the port keeps upstream's pause list: force-push to shared branches, deploys, data deletion, customer messages. the operator's prompt is merge permission.

per `omp://approval-mode.md`, subagents run `yolo`, so every command runs unprompted, and a `prompt` result is rejected, not asked. a backstop has to refuse. bash's critical patterns don't cover a force-push to trunk or a repo delete, so `pstackpolicy` refuses those two. the rest has no command shape and stays prose. details in `plugins/pstack/README.md`.

nothing vetoes a malformed subagent result. neither extension registers `session_stop`. the backstop is the root reading each result (`skill://pstack-omp`). a local `~/.omp/agent/extensions/proofgate/` implements that veto, dormant unless `$OMP_PROOF_FILE` is set. this repository neither ships nor requires it.

## probes

state the probe, not the version. `smoke-plugin.mjs` is the probe for `skill://pstack-omp`. it compares every `` `setting` = `value` `` there with the defaults of the omp on PATH, and checks which fields and tools a stock `task` call and its child get. a failure after an omp bump means the contract is wrong, so fix the contract. `gate.yml` pins the omp it runs on; bump that pin when you upgrade omp.

`contract size` in `check-port.sh` caps `pstack-omp` and `omp-mechanics`, because pinned sessions load them. cut text before raising the cap.

```bash
grep -c -a -F 'Pin or unpin a mode skill' "$(command -v omp)"   # nonzero: omp pins modes natively, retire potetomode
grep -a -A40 'src/tools/builtin-names.ts' "$(readlink -f "$(command -v omp)")"   # builtin tools: wait, no hub
```

maintainer install: `omp plugin link <checkout>/plugins/pstack`, live with no relink. user install is in `plugins/pstack/README.md`.
