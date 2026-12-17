# Flow

A new or changed Flow.

1. **Check the object's automation.** List the triggers and record-triggered Flows on the object. Aim for one record-triggered Flow per object and trigger context, or a TAF Flow action on a TAF-managed object.
2. **Pick the flow type.** Use before-save for same-record field updates (no DML, much faster). Use after-save for related records, callouts, or actions. Use scheduled or async paths for heavy work. Move to Apex when the logic is complex or high-volume, and say why.
3. **Name it** `<Object>_<TriggerType>_<Purpose>` (for example `Opportunity_RT_UpdateStageDates`), with element and variable prefixes (`get_`, `dec_`, `var_`, `col_`). Give every element a description.
4. **Build it.** Set precise entry conditions and "only when updated to meet the conditions". Guard recursion with `$Record__Prior`. No Get Records, DML, or subflow inside loops ([principle-bulkify](../../principle-bulkify/SKILL.md)). No hard-coded Ids ([principle-no-hard-coded-ids](../../principle-no-hard-coded-ids/SKILL.md)). Decide system or user context on purpose.
5. **Add fault paths** on every Get Records, DML, Apex action, and callout. Log `{!$Flow.FaultMessage}` with the Nebula Logger invocable actions when `nebula-logger` is on, otherwise with the project's own logging ([principle-log-with-nebula](../../principle-log-with-nebula/SKILL.md)).
6. **Test.** Add a Flow Test for record-triggered flows. Add an Apex real-DML test that inserts 200 records and asserts the outcome.
7. **Verify** with [verify-in-org](../../verify-in-org/SKILL.md), then review with [flow-review](../../flow-review/SKILL.md).
8. Run [Opening a PR](opening-a-pr.md).

**Reply:** the flow type and why, entry conditions, fault handling, test evidence, and the activation step a deployer must take.
