# Trigger automation

New behavior that runs when records of an object are created, updated, deleted, or undeleted.

**When `trigger-actions-framework` is off** in `sfstack.json` ([Project stack](../../sf-mode/SKILL.md#project-stack)): skip the TAF parts of steps 1-4. Add the behavior as a method on the object's single handler class per [principle-logic-less-triggers](../../principle-logic-less-triggers/SKILL.md), and don't route a handler trigger to Refactor to framework.

1. **Check the object's current automation.** `Grep` case-insensitively (`-i`) for `trigger\s+\w+\s+on\s+<Object>\b` under the package directories. Also list record-triggered Flows on the object (`Grep` for `<object><Object></object>` in `*.flow-meta.xml`). If a trigger exists that does not only call `MetadataTriggerHandler`, stop and run [Refactor to framework](refactor-to-framework.md) first.
2. **Decide Apex or Flow.** A same-record field update with simple logic can be a before-save Flow, registered as a TAF Flow action if the object is TAF-managed. Anything with queries, callouts, or complex logic is an Apex action. State the choice and why.
3. **Name the action and its contexts.** `TA_<Object>_<Purpose>`, with only the contexts it needs. Pick an order number that leaves gaps (10, 20, 30) and fits after the actions it depends on.
4. **Scaffold** with [scaffold-trigger-action](../../scaffold-trigger-action/SKILL.md). If the action queries, add or extend the selector with [scaffold-selector](../../scaffold-selector/SKILL.md).
5. **Write the logic** in the action, or in a service the action calls when it is more than a few lines. Apply [principle-bulkify](../../principle-bulkify/SKILL.md), [principle-user-mode-security](../../principle-user-mode-security/SKILL.md), and [principle-log-with-nebula](../../principle-log-with-nebula/SKILL.md).
6. **Test.** One unit test of the action's logic, plus one real-DML test that inserts or updates 200 records through the trigger and asserts the outcome. Follow [principle-test-behavior](../../principle-test-behavior/SKILL.md).
7. **Verify** with [verify-in-org](../../verify-in-org/SKILL.md), then review with [apex-review](../../apex-review/SKILL.md).
8. Run [Opening a PR](opening-a-pr.md).

**Reply:** the action, its context and order, why Apex or Flow, test evidence, and the metadata records a deployer must include.
