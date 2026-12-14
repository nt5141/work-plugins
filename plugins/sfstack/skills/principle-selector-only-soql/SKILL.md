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
- The selector's sharing and field-level-security mode is stated, not assumed. Confirm SOQL Lib's defaults at https://soql.beyondthecloud.dev/ before relying on them.

**Reference:** [SOQL Lib](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#4-soql-lib), [Security principles](../../resources/Salesforce-Development-Best-Practices.md#4-security-principles).
