---
name: scaffold-trigger-action
description: Generate a Trigger Actions Framework action for an object - the trigger (if missing), the sObject Trigger Setting and Trigger Action metadata records, the action class, and its unit and real-DML tests. Use when adding new record-triggered automation on an object in a project that uses TAF.
---

# Scaffold a trigger action

Inputs: the object API name, the trigger contexts (before or after, insert, update, delete, undelete), and a short purpose in PascalCase (`SetDefaults`, `ValidateStage`). Ask for any that are missing.

## 1. Prechecks (stop on any failure)

0. **Project stack.** Settle `trigger-actions-framework` per [Project stack](../sf-mode/SKILL.md#project-stack). If it's off, stop: "TAF is off in sfstack.json". Add the behavior per the off rule in [principle-logic-less-triggers](../principle-logic-less-triggers/SKILL.md) instead.
1. **Existing triggers.** `Grep` case-insensitively (`-i`) for `trigger\s+\w+\s+on\s+<Object>\b` under the package directories in `sfdx-project.json`. If a trigger exists whose body is anything other than `new MetadataTriggerHandler().run();`, stop. Tell the user the object has a legacy trigger and route to the [Refactor to framework](../sf-mode/playbooks/refactor-to-framework.md) playbook. Its first unit converts the trigger to the handler call, and after that this skill runs normally. Never add a second trigger.
2. **TAF installed.** Look for `MetadataTriggerHandler.cls` in the project, a TAF alias in `sfdx-project.json` `packageAliases`, or run `sf package installed list --target-org <org>`. If TAF is absent, stop and give the install steps from https://github.com/mitchspano/trigger-actions-framework. Take the package version Id from its README. Never write a version Id from memory.
3. **API version.** Read `sourceApiVersion` from `sfdx-project.json`. Use it in every `-meta.xml` below.
4. **Names.** Set `<Name>` to the object API name with any `__c` suffix removed and `__` replaced by `_` (`Invoice__c` gives `Invoice`), because Apex class names and metadata DeveloperNames can't contain `__`. The action class is `TA_<Name>_<Purpose>`. DeveloperNames and labels must be 40 characters or fewer. Shorten the purpose if needed.

## 2. Files

All paths are under the default package directory, usually `force-app/main/default/`.

**`triggers/<Name>Trigger.trigger`**, only if no trigger exists. List all seven contexts, so later actions need no trigger change:

```apex
trigger <Name>Trigger on <Object> (
    before insert, after insert, before update, after update,
    before delete, after delete, after undelete
) {
    new MetadataTriggerHandler().run();
}
```

with `<Name>Trigger.trigger-meta.xml`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<ApexTrigger xmlns="http://soap.sforce.com/2006/04/metadata">
    <apiVersion>{sourceApiVersion}</apiVersion>
    <status>Active</status>
</ApexTrigger>
```

**`customMetadata/sObject_Trigger_Setting.<Name>.md-meta.xml`**, only if missing:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label><Name></label>
    <protected>false</protected>
    <values>
        <field>Object_API_Name__c</field>
        <value xsi:type="xsd:string"><Object></value>
    </values>
    <values>
        <field>Bypass_Execution__c</field>
        <value xsi:type="xsd:boolean">false</value>
    </values>
</CustomMetadata>
```

For a namespaced object, also set `Object_Namespace__c`.

**`classes/TA_<Name>_<Purpose>.cls`**, plus a `-meta.xml` with `<ApexClass>`, the same `apiVersion`, and `<status>Active</status>`. Implement only the chosen context interfaces. TAF passes `List<SObject>`, so cast inside:

| Interface | Method |
|---|---|
| `TriggerAction.BeforeInsert` | `void beforeInsert(List<SObject> triggerNew)` |
| `TriggerAction.AfterInsert` | `void afterInsert(List<SObject> triggerNew)` |
| `TriggerAction.BeforeUpdate` | `void beforeUpdate(List<SObject> triggerNew, List<SObject> triggerOld)` |
| `TriggerAction.AfterUpdate` | `void afterUpdate(List<SObject> triggerNew, List<SObject> triggerOld)` |
| `TriggerAction.BeforeDelete` | `void beforeDelete(List<SObject> triggerOld)` |
| `TriggerAction.AfterDelete` | `void afterDelete(List<SObject> triggerOld)` |
| `TriggerAction.AfterUndelete` | `void afterUndelete(List<SObject> triggerNew)` |

```apex
public with sharing class TA_<Name>_<Purpose> implements TriggerAction.BeforeInsert {
    public void beforeInsert(List<SObject> triggerNew) {
        for (<Object> record : (List<<Object>>) triggerNew) {
            // single-purpose, bulk-safe logic
        }
    }
}
```

In update contexts, build `Map<Id, <Object>> oldById = new Map<Id, <Object>>((List<<Object>>) triggerOld);` and act only on records whose relevant field changed. Queries go through the object's selector ([scaffold-selector](../scaffold-selector/SKILL.md)). Apply [principle-bulkify](../principle-bulkify/SKILL.md) and [principle-log-with-nebula](../principle-log-with-nebula/SKILL.md). Don't call `Logger.saveLog()` from inside an action. The trigger transaction saves once, as that principle describes.

**`customMetadata/Trigger_Action.TA_<Name>_<Purpose>.md-meta.xml`.** Add one context `<values>` block per context, each pointing at the sObject Trigger Setting DeveloperName:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label>TA_<Name>_<Purpose></label>
    <protected>false</protected>
    <values>
        <field>Apex_Class_Name__c</field>
        <value xsi:type="xsd:string">TA_<Name>_<Purpose></value>
    </values>
    <values>
        <field>Before_Insert__c</field>
        <value xsi:type="xsd:string"><Name></value>
    </values>
    <values>
        <field>Order__c</field>
        <value xsi:type="xsd:double">10.0</value>
    </values>
    <values>
        <field>Bypass_Execution__c</field>
        <value xsi:type="xsd:boolean">false</value>
    </values>
    <values>
        <field>Description__c</field>
        <value xsi:type="xsd:string"><one sentence: what the action does></value>
    </values>
</CustomMetadata>
```

The context fields are `Before_Insert__c`, `After_Insert__c`, `Before_Update__c`, `After_Update__c`, `Before_Delete__c`, `After_Delete__c`, and `After_Undelete__c`. For the order, list the existing `Trigger_Action.*` records for the same object and context, then pick a number in a gap (steps of 10). If the project's TAF version differs from these field names, read the fields under `objects/Trigger_Action__mdt/fields/` in the TAF source and follow them.

**`classes/TA_<Name>_<Purpose>Test.cls`** with `@IsTest`, following [principle-test-behavior](../principle-test-behavior/SKILL.md):

- A unit test that calls the action method directly with in-memory records (no DML for before contexts) and asserts the changed fields.
- A real-DML test that inserts or updates 200 records through the trigger inside `Test.startTest()` and `Test.stopTest()`, queries them back, and asserts the outcome. This proves the metadata wiring.
- A negative case: records that should not be touched are unchanged.

## 3. Check before handing back

- `Grep` confirms exactly one trigger on the object.
- Every class has its `-meta.xml`. The Trigger Action record's `Apex_Class_Name__c` matches the class name exactly.
- Format the new `.cls` and `.trigger` files with [prettier-apex](../prettier-apex/SKILL.md). The templates above show structure, not the project's style.
- Run [verify-in-org](../verify-in-org/SKILL.md) for the new files and their test class. It includes the [pmd-apex](../pmd-apex/SKILL.md) check.

**Reference:** [Trigger Actions Framework](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#2-trigger-actions-framework), [Plugin guidance](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#8-plugin-guidance).
