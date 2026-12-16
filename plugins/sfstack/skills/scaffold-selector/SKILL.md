---
name: scaffold-selector
description: Generate or extend a SOQL Lib selector class (SOQL_<Object>) and its mock-based test. Use when code needs to query an object in a project that uses SOQL Lib, or when moving inline SOQL into a selector.
---

# Scaffold a selector

Inputs: the object API name, the default fields most callers need, and the reusable filters callers need (`byAccountIds`, `isOpen`). Ask for any that are missing.

## 1. Prechecks

1. **SOQL Lib on and installed.** Settle `soql-lib` per [Project stack](../sf-mode/SKILL.md#project-stack). If it's off, stop: "SOQL Lib is off in sfstack.json", and follow the off rule in [principle-selector-only-soql](../principle-selector-only-soql/SKILL.md). If it's on (or there's no `sfstack.json`), look for `SOQL.cls` in the project, or a SOQL Lib alias in `sfdx-project.json`. If it's absent, stop and point to https://soql.beyondthecloud.dev/ for install steps, or to `/sfstack:sf-setup`. With namespace `btcdev`, write `btcdev.SOQL` wherever the templates below say `SOQL` as a type (`extends btcdev.SOQL implements btcdev.SOQL.Selector`, `btcdev.SOQL.mock`).
2. **Existing selector.** Look for `SOQL_<Name>.cls` or any class that `extends SOQL` for the object. If one exists, add to it. Never create a second selector for the same object.
3. **Project conventions.** If the project's selectors differ from the template below (naming, security defaults, composition), follow the project. If the project includes SOQL Lib's own `soql-lib-selector` or `soql-lib-testing` skills, follow those too.
4. **Names.** `<Name>` is the object API name with `__c` removed (`Invoice__c` gives `SOQL_Invoice`), because Apex class names can't contain `__`. Read `sourceApiVersion` from `sfdx-project.json` for the `-meta.xml`.

## 2. Selector

`classes/SOQL_<Name>.cls`, plus a `-meta.xml` with `<ApexClass>`, the same `apiVersion`, and `<status>Active</status>`:

```apex
public inherited sharing class SOQL_<Name> extends SOQL implements SOQL.Selector {
    @TestVisible
    private static final String MOCK_ID = 'SOQL_<Name>';

    public static SOQL_<Name> query() {
        return new SOQL_<Name>();
    }

    private SOQL_<Name>() {
        super(<Object>.SObjectType);
        with(<Object>.Id, <Object>.Name);
        systemMode();
        withoutSharing();
        mockId(MOCK_ID);
    }

    public SOQL_<Name> byParentIds(Set<Id> parentIds) {
        whereAre(Filter.with(<Object>.<ParentField>).isIn(parentIds));
        return this;
    }
}
```

Rules:

- The constructor is private, calls `super(...)` first, and calls `mockId(MOCK_ID)` last. It has no `WHERE`.
- Default fields are only those most callers read. Callers add more with `.with(...)`.
- Filter methods return the selector and end with `return this;`. Use `.ignoreWhen(<blank check>)` for optional parameters.
- Business-specific conditions, ordering, limits, and the result method stay at the call site.
- With this template the selector runs in system mode. Every user-facing caller (`@AuraEnabled`, REST, Visualforce) must call `.userMode()` ([principle-user-mode-security](../principle-user-mode-security/SKILL.md)).

Callers chain selector methods first, then the inherited ones:

```apex
List<Opportunity> open = SOQL_Opportunity.query()
    .byAccountIds(accountIds)
    .isOpen()
    .with(Opportunity.Amount)
    .orderBy(Opportunity.CloseDate)
    .setLimit(50)
    .toList();
```

## 3. Test

Test the code that calls the selector with `SOQL.mock`, not with inserted records:

```apex
SOQL.mock(SOQL_<Name>.MOCK_ID).thenReturn(new List<<Object>>{ new <Object>(Name = 'Test') });
```

- Register the mock before calling the code under test. Reference `SOQL_<Name>.MOCK_ID`, never the string.
- Set every field the code reads on the mocked records, including any key fields.
- Filters that only the database can apply (`WHERE` logic) need one test with inserted records that runs the real query. Mocks ignore `WHERE`.
- Follow [principle-test-behavior](../principle-test-behavior/SKILL.md).

## 4. Check before handing back

- Format the new and changed files with [prettier-apex](../prettier-apex/SKILL.md). The template above shows structure, not the project's style.
- The new selector compiles with its callers. Run [verify-in-org](../verify-in-org/SKILL.md).
- No inline SOQL for this object remains in the classes you touched ([principle-selector-only-soql](../principle-selector-only-soql/SKILL.md)).

**Reference:** [SOQL Lib](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#4-soql-lib).
