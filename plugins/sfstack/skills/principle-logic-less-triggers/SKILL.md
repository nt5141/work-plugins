---
name: principle-logic-less-triggers
description: Apply when creating or changing a trigger or any record-triggered automation on an object. One trigger per object, containing only the Trigger Actions Framework handler call.
---

# Logic-less triggers

One trigger per object. Its body is only `new MetadataTriggerHandler().run();` in every context. New behavior is a new Trigger Actions Framework (TAF) action class plus a Trigger Action custom metadata record with an explicit order. It is never a second trigger and never code in the trigger body.

**Check**
- `Grep` case-insensitively (`-i`) for `trigger\s+\w+\s+on\s+<Object>\b` across the package directories. More than one hit is a defect.
- The trigger body contains nothing but the handler call.
- Each action class is named `TA_<Object>_<Purpose>`, does one job, and implements only the context interfaces it needs.
- Trigger Action order numbers leave gaps (10, 20, 30) so actions can be inserted later.
- An object with a legacy handler trigger is moved to TAF through the `refactor-to-framework` playbook, not extended in place.

**When `trigger-actions-framework` is off** in `sfstack.json` ([Project stack](../sf-mode/SKILL.md#project-stack)): still one trigger per object, and its body is one call to the object's single handler class (`<Object>TriggerHandler`), which dispatches by context. New behavior is a new method on that handler, one per purpose, bulk-safe. The `TA_` naming, Trigger Action metadata and order checks don't apply, and a handler trigger is not routed to `refactor-to-framework`.

**Reference:** [Trigger Actions Framework](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#2-trigger-actions-framework), [Plugin guidance](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#8-plugin-guidance).
