---
name: flow-review
description: Review Salesforce Flow metadata for bulkification, fault handling, hard-coded Ids, naming, and trigger design. Use when the user asks to review, audit or check a Flow, or a pull request that changes *.flow-meta.xml files.
---

# Flow Review

Review the Flows the user points at. If none is given, review the changed `force-app/**/flows/*.flow-meta.xml` files in the current git diff. Read the XML directly. The element names below are Flow metadata tags.

## Process

1. List the Flows in scope. For each, note `<processType>`, and for record-triggered Flows the `<start>` block: `<object>`, `<recordTriggerType>`, `<triggerType>` (`RecordBeforeSave` or `RecordAfterSave`), and the entry `<filters>`.
2. List the other automation on the same object: triggers, TAF Trigger Action records, and other record-triggered Flows.
3. Check each category below, citing the file and the element `<name>` for every finding.
4. Report in the shared output format.

## Checklist

**Bulkification** ([principle-bulkify](../principle-bulkify/SKILL.md))
- A `<loops>` element whose path reaches `<recordLookups>`, `<recordCreates>`, `<recordUpdates>`, `<recordDeletes>`, `<subflows>`, or `<actionCalls>` before it returns to the loop. Follow the `<connector>` and `<nextValueConnector>` targets.

**Fault handling** ([principle-log-with-nebula](../principle-log-with-nebula/SKILL.md))
- A `<recordLookups>`, `<recordCreates>`, `<recordUpdates>`, `<recordDeletes>`, or `<actionCalls>` element with no `<faultConnector>`
- Fault paths that end without logging (`{!$Flow.FaultMessage}` through the Nebula Logger action or a log record) or without telling a user or admin

**Hard-coded values** ([principle-no-hard-coded-ids](../principle-no-hard-coded-ids/SKILL.md))
- `<stringValue>` matching a 15- or 18-character Id
- Record type or queue matched by Id or label instead of `DeveloperName`

**Trigger design** ([principle-logic-less-triggers](../principle-logic-less-triggers/SKILL.md))
- An after-save Flow that only updates fields on the triggering record. It should be before-save.
- More than one record-triggered Flow for the same object and context when the object is TAF-managed or could be consolidated
- No entry `<filters>`, or a `<doesRequireRecordChangedToMeetCriteria>` setting that lets it re-fire
- Updates to the triggering record in after-save without a `$Record__Prior` change check (recursion)

**Readability and naming**
- Flow API name not in the `<Object>_<TriggerType>_<Purpose>` form
- Elements and variables without type prefixes (`get_`, `dec_`, `var_`, `col_`) or without `<description>`
- Unused variables, or deeply nested decisions that a single Decision element with outcomes would replace

**Context and security**
- `<runInMode>` set to system mode without a stated reason, on a screen Flow or an autolaunched Flow called from user context

**Tests**
- A record-triggered Flow with no Flow Test (`force-app/**/flowtests/`) and no Apex test that fires it through DML

## Output format

Use the format from [apex-review](../apex-review/SKILL.md), titled `## Flow review: <scope>`, with the same severity meanings.

Do not modify the Flow unless asked. Say what can't be judged from metadata alone, such as whether the Flow is active in the target org.

**Reference:** [Flow best practices](../../resources/Salesforce-Development-Best-Practices.md#3-flow-best-practices), [Flow error handling](../../resources/Salesforce-Development-Best-Practices.md#flow).
