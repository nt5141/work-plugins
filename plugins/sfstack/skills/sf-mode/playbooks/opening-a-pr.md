# Opening a PR

The last step of every code playbook.

1. **Clean the history.** Make small, ordered commits with Conventional Commits titles (`feat(account): ...`, `fix(opportunity): ...`). A failing test lands before its fix.
2. **Check the diff.** It contains no stray `System.debug`, no commented-out code, no hard-coded Ids, and no unrelated formatting changes. Every new class has its `-meta.xml`, and every new custom metadata record is included.
3. **Write the PR body** with these sections:
   - **Why:** the goal in one or two sentences.
   - **What changed:** the classes, components, Flows, and metadata, grouped by layer.
   - **Verification:** the [verify-in-org](../../verify-in-org/SKILL.md) evidence block, pasted verbatim.
   - **Deployment notes:** metadata to include, permission set assignments, Flow activation, data steps, and the run order of any post-deploy scripts.
4. **Ask before pushing** the branch or opening the PR. Then push and open it with `gh pr create`.

**Reply:** the PR link, or the ready-to-paste title and body if the user hasn't approved the push.
