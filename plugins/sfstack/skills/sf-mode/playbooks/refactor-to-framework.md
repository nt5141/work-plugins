# Refactor to framework

Move legacy code onto the stack without changing behavior: handler triggers onto the Trigger Actions Framework, inline SOQL onto SOQL Lib selectors, and `System.debug` onto Nebula Logger.

1. **Inventory.** List every trigger, handler class, inline query, and `System.debug` in scope, with file and line. Move only onto frameworks that are on in `sfstack.json` ([Project stack](../../sf-mode/SKILL.md#project-stack)), and skip the steps for the others. Confirm each target framework is installed. If one is on but missing, stop and ask before adding it.
2. **Characterization tests first.** Write or extend real-DML tests that pin the current behavior of each trigger and service in scope, including 200-record cases. Run them and confirm they pass before you change anything.
3. **Convert the trigger first, by hand.** This unit runs before any other, so the old logic keeps running while you move it:
   - Replace the trigger body with `new MetadataTriggerHandler().run();` and make the trigger list all seven contexts. Delete any other trigger on the object, folding its call into the wrapper below.
   - Add the `sObject_Trigger_Setting` record for the object, as in [scaffold-trigger-action](../../scaffold-trigger-action/SKILL.md) step 2.
   - Add one wrapper action, `TA_<Name>_LegacyHandler`. It implements every context the old trigger handled, and each method calls the old handler exactly as the trigger body did. `Trigger.new`, `Trigger.oldMap`, and `Trigger.operationType` are still available inside a TAF action, so the old handler runs unchanged.
   - Register the wrapper with one `Trigger_Action` record per context at order `500`, leaving room on both sides for the actions you move out.
   - Run the characterization tests. They must pass before you continue. Commit.
4. **Move one unit at a time.** Each unit is one handler method, one query, or one block of logging. The trigger is now TAF-only, so the scaffold prechecks pass:
   - Handler logic becomes a `TA_<Name>_<Purpose>` action through [scaffold-trigger-action](../../scaffold-trigger-action/SKILL.md). Give it an order below `500` if it ran before the remaining legacy logic, and above `500` if it ran after. Delete the moved code from the old handler in the same unit.
   - Inline queries move into the object's selector through [scaffold-selector](../../scaffold-selector/SKILL.md).
   - `System.debug` on production paths becomes `Logger.*`, saved once per transaction as [principle-log-with-nebula](../../principle-log-with-nebula/SKILL.md) describes.
5. **After each unit,** run the characterization tests. They must still pass. Commit the unit.
6. **Delete the legacy code.** When the old handler is empty, delete it, the `TA_<Name>_LegacyHandler` wrapper, and the wrapper's `Trigger_Action` records in the same change. Don't leave compatibility shims.
7. **Verify** with [verify-in-org](../../verify-in-org/SKILL.md), then review with [apex-review](../../apex-review/SKILL.md).
8. Run [Opening a PR](opening-a-pr.md).

**Reply:** what moved, the order mapping from old to new, what was deleted, and the test output showing behavior is unchanged.
