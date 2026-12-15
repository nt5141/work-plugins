# Opening a PR

The last step of every code playbook.

1. **Format, then commit.** Format the changed Apex with [prettier-apex](../../prettier-apex/SKILL.md) before each commit, so formatting never lands as a separate noisy change. Make small, ordered commits with Conventional Commits titles (`feat(account): ...`, `fix(opportunity): ...`). A failing test lands before its fix.
2. **Check the diff.** It has no Critical [pmd-apex](../../pmd-apex/SKILL.md) findings, no stray `System.debug`, no hard-coded Ids (in Apex, LWC, or Flow XML, which PMD doesn't scan), no commented-out code, and no formatting changes to files you didn't otherwise touch. Every new class has its `-meta.xml`, and every new custom metadata record is included.
3. **Write the PR body** with these sections:
   - **Why:** the goal in one or two sentences.
   - **What changed:** the classes, components, Flows, and metadata, grouped by layer.
   - **Verification:** the [verify-in-org](../../verify-in-org/SKILL.md) evidence block, pasted verbatim.
   - **Deployment notes:** metadata to include, permission set assignments, Flow activation, data steps, and the run order of any post-deploy scripts.
4. **Ask before pushing** the branch or opening the PR. Then push and open it with `gh pr create`.

**Reply:** the PR link, or the ready-to-paste title and body if the user hasn't approved the push.
