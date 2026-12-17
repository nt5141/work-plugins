---
name: principle-selector-only-soql
description: Apply when writing or reviewing a query. Queries live in a SOQL Lib selector per object, use bind variables, and select only the fields needed.
---

# Selector-only SOQL

Every query lives in one selector class per object, `SOQL_<Object>`, built on SOQL Lib. Services, controllers, and action classes call the selector. They never write inline SOQL. This keeps security mode, field lists, and test mocks in one place.

**Check**
- No inline `[SELECT ...]` or `Database.query(` in services, controllers, or action classes when a selector exists or should exist.
- No string-concatenated SOQL. Filters use the builder's filter methods or bind variables. Dynamic field or object names come from an allowlist.
- Each query selects only the fields its caller reads.
- Selectors follow the project's existing convention. SOQL Lib's own template is `inherited sharing` with `systemMode(); withoutSharing();` in the constructor. Every entry point that returns data to a user (`@AuraEnabled`, REST, Visualforce) then calls `.userMode()` on the query. Check that the call is present.
- Filter methods on the selector return the selector (`return this;`), not a list. The caller picks fields, ordering, limits, and the result method.

**SOQL Lib as a package** (`soql-lib` namespace `btcdev`): the base class is `btcdev.SOQL`, so selectors `extend btcdev.SOQL implements btcdev.SOQL.Selector`, filters use `btcdev.SOQL.Filter`, and tests call `btcdev.SOQL.mock`.

**When `soql-lib` is off** in `sfstack.json` ([Project stack](../sf-mode/SKILL.md#project-stack)): queries still live in one selector class per object, a plain `<Object>Selector` with `inherited sharing`. Its methods take bind variables, run `WITH USER_MODE` (or `Database.queryWithBinds(..., AccessLevel.USER_MODE)`) unless they document why system mode is needed, and return lists. The `SOQL_` naming, the builder-filter rule and the `.userMode()` check don't apply. Plain selectors are injectable, so tests stub them ([principle-inject-to-mock](../principle-inject-to-mock/SKILL.md)).

**Reference:** [SOQL Lib](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#4-soql-lib), [Security principles](../../resources/Salesforce-Development-Best-Practices.md#4-security-principles).
