# pstack-omp

[poteto](https://x.com/poteto)'s [pstack](https://github.com/cursor/plugins/tree/main/pstack), for [omp](https://github.com/can1357/oh-my-pi).

if you want to go fast, go deep first. pstack helps you write less, but higher quality code. this repo rewrites it for omp and keeps it in sync with upstream every day.

## install

```
/marketplace add negoro26/pstack-omp
/marketplace install pstack@pstack-omp
```

## use

```
/poteto-mode fix the flaky login test and prove it with a passing run
```

that's it. `/poteto-mode` pins the router for the session, and the router picks the other skills for you. `/poteto-mode off` unpins it. stuck? ask `/skill:poteto-help`. new here? read the [pstack guide](https://github.com/cursor/plugins/tree/main/pstack/docs/guide).

each agent runs on its frontmatter model, else your chat model. to pick your own, set `task.agentModelOverrides` in `~/.omp/agent/config.yml` ([how](plugins/pstack/skills/omp-mechanics/SKILL.md#choose-models)). a review panel is only a second opinion when its agents run different model families.

## how it stays honest

- the plugin is a build, not a copy. `omp-port/` rewrites upstream for omp, and ci fails when the tree differs from a clean rebuild.
- a bot syncs upstream daily and merges only when that gate passes.
- `pstackpolicy` refuses a force-push to main and deleting the repo. everything else, merges included, is your call.

more in [`PORTING.md`](PORTING.md) and [`plugins/pstack/README.md`](plugins/pstack/README.md). mit, lauren tan's copyright kept.
