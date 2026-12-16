# Apex feature

A service, controller, batch, queueable, schedulable, or invocable action.

1. **Trace what exists.** Find the services, selectors, and controllers this feature touches. Reuse before adding.
2. **Name the layer and the data shape.** Say which class owns each part: controller (thin entry point), service (business logic), selector (queries), domain or action (record rules). Name the input and output types before writing logic.
3. **Pick the async type deliberately** when work is asynchronous. Queueable is the default. Use Batch for very large volumes. Don't use `@future` for new work. Queueables get a `Finalizer` and batches implement `Database.RaisesPlatformEvents`.
4. **Queries.** Add or extend the selector with [scaffold-selector](../../scaffold-selector/SKILL.md). Apply [principle-selector-only-soql](../../principle-selector-only-soql/SKILL.md).
5. **Integrations.** For each external API the feature calls, add or extend its client with [scaffold-callout](../../scaffold-callout/SKILL.md). Apply [principle-callouts-through-named-credentials](../../principle-callouts-through-named-credentials/SKILL.md). Callouts started from a trigger go through a Queueable.
6. **Write the code.** Inject collaborators per [principle-inject-to-mock](../../principle-inject-to-mock/SKILL.md). Enforce access per [principle-user-mode-security](../../principle-user-mode-security/SKILL.md). Log and save once per entry point per [principle-log-with-nebula](../../principle-log-with-nebula/SKILL.md). Keep it bulk-safe per [principle-bulkify](../../principle-bulkify/SKILL.md).
7. **Test.** Unit-test the service with mocks: Apex Mockery when `apex-mockery` is on (confirm its API names in https://github.com/salesforce/apex-mockery), otherwise hand-written stubs. Add one real-DML test for each entry point. Cover the bulk, negative, and `System.runAs` cases per [principle-test-behavior](../../principle-test-behavior/SKILL.md).
8. **Verify** with [verify-in-org](../../verify-in-org/SKILL.md), then review with [apex-review](../../apex-review/SKILL.md).
9. Run [Opening a PR](opening-a-pr.md).

**Reply:** what you built, the layer each class sits in, the decisions and the principles behind them, test evidence, and open questions.
