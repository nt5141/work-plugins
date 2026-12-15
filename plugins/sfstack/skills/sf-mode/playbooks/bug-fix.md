# Bug fix

Reproduce a defect, find the root cause, and fix it with evidence.

Every line you ship traces to evidence. A change that "might help" is a hypothesis, not a fix.

1. **Reproduce it with a failing test.** Write the Apex or Jest test that shows the wrong behavior, run it, and paste the failure. If it can't be reproduced in a test, reproduce it in a scratch org with `sf apex run` or the UI path, and record exactly what you did. Anonymous Apex in a sandbox or production commits data and fires automation, so ask first (see [sf-mode](../SKILL.md) Autonomy).
2. **Find the root cause.** List the candidate causes and rule them out one at a time with evidence. When state is unclear, read Nebula Logger entries, run `sf apex tail log --target-org <org>`, or add temporary `Logger.debug` calls. Check the order of automation on the object (TAF action order, Flows, other triggers) and whether governor limits are involved.
3. **Fix at the root,** with the smallest change the evidence supports. A guard is a fix only when the state it handles is legitimate. Apply the principles that touch the changed code.
4. **Prove it.** The failing test now passes. Run [verify-in-org](../../verify-in-org/SKILL.md) for the touched classes and their callers.
5. **Commit the failing test before the fix,** so the history shows red then green.
6. Run [Opening a PR](opening-a-pr.md).

**Reply:** what was broken, the root cause, the fix, and the failing-then-passing test output verbatim.
