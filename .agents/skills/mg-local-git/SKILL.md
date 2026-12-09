---
name: mg-local-git
description: Prepare, review, commit, or promote Mystical Garden changes locally. Use for worktrees, GitHub Desktop compatibility, collaborator changes, and copy-ready handoffs.
---

# Mystical Garden local Git integration

Read [the continuity handoff](../../../docs/CONTINUITY.md), the [roadmap](../../../docs/ROADMAP.md), and the relevant local checkpoint. Before starting, run `git status --short --branch`, `git rev-parse HEAD`, and `git worktree list`. Inspect pending edits in the relevant checkout before touching overlapping files. GitHub Desktop can review ordinary local branches and commits. A remote is optional.

1. Develop on a local feature branch or an isolated worktree when main contains unrelated edits or another collaborator owns part of the checkout. Preserve existing staged, unstaged, and untracked work. Preserve unrelated import metadata and line endings. Leave other worktrees and collaborator-owned areas alone unless the task covers them.
2. Review the actual diff, including untracked deliverables, binary resources, and sidecars where appropriate. Verify the affected behavior with the existing validation gates. Record changes in continuity when the accepted checkpoint or handoff changes. Stage only the reviewed files, then review `git diff --cached` and `git diff --cached --check` before making the focused commit.
3. Promote only an authorized, verified commit. Confirm the destination ref, compare the incoming paths with existing work, and prefer `git merge --ff-only` when ancestry allows it. Preserve and verify existing pending state. Follow the project's integration precedent in [enemy integration status](../../../docs/ENEMY_INTEGRATION_STATUS.md#preservation-and-recovery) when an authorized promotion needs conflict handling. Stop for a material conflict in user or collaborator work that cannot be resolved within scope. Never rewrite history destructively, stash automatically, push remotely, or promote a branch without authorization.
4. Verify the resulting commit and working-tree status. Finish substantive work with a copy-ready summary in chat covering the change, tests and results, commit and destination, and unresolved issues. State explicitly when the result is a feature-branch commit awaiting promotion.
