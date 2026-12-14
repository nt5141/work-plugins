---
name: apex-review
description: Review Apex classes, triggers and test classes for governor-limit risks, security, bulkification and test quality. Use when the user asks to review, audit or check Apex code, a trigger, or a Salesforce pull request.
---

# Apex Review

Review the Apex the user points at (file, folder, or diff). If none is given, review the changed `.cls` and `.trigger` files in the current git diff.

## Process

1. Identify the files in scope (`force-app/**/classes`, `triggers`) and their paired test classes.
2. Check each category below, noting file and line for every finding.
3. Report findings grouped by severity, then a short summary.

## Checklist

**Governor limits and bulkification**
- SOQL or DML inside loops
- Triggers or handlers that assume a single record (`Trigger.new[0]`)
- Unbounded queries (no `LIMIT`, no selective `WHERE`)
- Missing collections/maps for lookups; repeated queries for the same data

**Security**
- Missing `with sharing` / `inherits sharing` declarations
- Dynamic SOQL built from unescaped input (use bind variables or `String.escapeSingleQuotes`)
- Missing CRUD/FLS enforcement (`WITH USER_MODE`, `Security.stripInaccessible`)
- Hard-coded record IDs, credentials or endpoints

**Design**
- More than one trigger per object; logic inside the trigger body instead of a handler
- Recursion not guarded
- Mixed DML (setup vs non-setup objects) risks
- Callouts after DML in the same transaction

**Tests**
- Assertions present and meaningful (not just coverage)
- Bulk test (200+ records), negative path, and permission-context (`System.runAs`) tests
- `SeeAllData=true` avoided; test data created via a factory

## Output format

```
## Apex review: <scope>

### Critical
- <File>:<line> — <issue>. Fix: <suggestion>

### Warning
- ...

### Suggestion
- ...

### Summary
<2-3 sentences: overall risk and top priority fix>
```

Do not modify code unless asked. If something cannot be verified from the code alone (e.g. org-level sharing settings), say so rather than guessing.
