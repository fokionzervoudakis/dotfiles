# Skills

## Continual learning for coding agents

`improve` and `distill` form a feedback loop that carries my review decisions into later pitches.

1. [`improve`](improve/SKILL.md) reads a repo and pitches one fix or change.
2. I accept, change, or reject it, and the decision is logged with its reason in
   that repo's `docs/ideas.md` ([example](../../docs/ideas.md)).
3. [`distill`](distill/SKILL.md) reads logs across repos and turns recurring
   rejections and changes into [lessons](improve/memory.md).
4. `improve` follows those lessons, and skips ideas already logged, before it
   pitches again.

## Other skills

- [`cleanup`](cleanup/SKILL.md) brings a machine back in line with this repo.
- [`commit`](commit/SKILL.md) splits the working tree into related commits and tests each one.
- [`spawn`](spawn/SKILL.md) hands agreed work to a new Claude session in its own worktree.
