# Refactor to framework

Move legacy code onto the stack without changing behavior: handler triggers onto the Trigger Actions Framework, inline SOQL onto SOQL Lib selectors, and `System.debug` onto Nebula Logger.

1. **Inventory.** List every trigger, handler class, inline query, and `System.debug` in scope, with file and line. Confirm the target frameworks are installed in the project. If one isn't, stop and ask before adding it.
2. **Characterization tests first.** Write or extend real-DML tests that pin the current behavior of each trigger and service in scope, including 200-record cases. Run them and confirm they pass before you change anything.
3. **Move one unit at a time.** Each unit is one trigger context, one handler method, or one query:
   - Handler logic becomes a `TA_<Object>_<Purpose>` action through [scaffold-trigger-action](../../scaffold-trigger-action/SKILL.md), with an order that keeps the old execution order.
   - Inline queries move into the object's selector through [scaffold-selector](../../scaffold-selector/SKILL.md).
   - `System.debug` on production paths becomes `Logger.*` with one `saveLog()` per entry point.
4. **After each unit,** run the characterization tests. They must still pass. Commit the unit.
5. **Delete the legacy code in the same change.** Remove the old handler class and any now-empty methods. When the last context moves, replace the trigger body with the handler call. Don't leave compatibility shims.
6. **Verify** with [verify-in-org](../../verify-in-org/SKILL.md), then review with [apex-review](../../apex-review/SKILL.md).
7. Run [Opening a PR](opening-a-pr.md).

**Reply:** what moved, the order mapping from old to new, what was deleted, and the test output showing behavior is unchanged.
