---
name: apex-review
description: Review Apex classes, triggers and test classes for governor-limit risks, security, bulkification, framework use (Trigger Actions Framework, SOQL Lib, Nebula Logger) and test quality. Use when the user asks to review, audit or check Apex code, a trigger, or a Salesforce pull request.
---

# Apex Review

Review the Apex the user points at (file, folder, or diff). If none is given, review the changed `.cls` and `.trigger` files in the current git diff, plus any custom metadata records under `customMetadata/Trigger_Action.*` that changed with them.

## Process

1. Identify the files in scope (`force-app/**/classes`, `triggers`, `customMetadata`) and their paired test classes.
2. Settle which frameworks the project uses per [Project stack](../sf-mode/SKILL.md#project-stack). Apply a framework's checks only when it's on, and apply the "when off" rule of each principle for the ones that are off. Never report an off framework as missing. Without `sfstack.json`, detect them: TAF (`MetadataTriggerHandler`), SOQL Lib (`SOQL.cls` or `extends SOQL`), Nebula Logger (`Logger.` calls or the package in `sfdx-project.json`), RestClient (`extends RestClient`, or a class building `callout:` endpoints), HTTP Mock Lib (`HttpMock` in tests). Note a missing framework as a Suggestion.
3. Run [pmd-apex](../pmd-apex/SKILL.md) on the files in scope, if it can run. Fold its findings into your report at the severity it gives, and mark them `(PMD)`. If PMD can't run, say why and check every line below by hand.
4. Check each category below, noting file and line for every finding. When PMD ran, these lines are covered and need no second look: SOQL or DML written directly inside a loop in the same method, `Trigger.new[0]`, a missing sharing declaration, dynamic SOQL from input, hard-coded Ids in Apex, `System.debug`, empty catch blocks, test methods with no assertions, and `SeeAllData=true`. PMD can't see the rest. Always check these by hand:
   - a query or DML inside a helper called from a loop,
   - a system-mode SOQL Lib selector reached from a user-facing entry point without `.userMode()`,
   - Ids in Flow XML or LWC,
   - recursion, mixed DML, and callouts after DML,
   - layering and framework wiring, such as a TAF action with no Trigger Action record,
   - whether test assertions check real behavior.
5. Report findings grouped by severity, then a short summary. Ignore formatting. That's [prettier-apex](../prettier-apex/SKILL.md)'s job.

## Checklist

**Governor limits and bulkification** ([principle-bulkify](../principle-bulkify/SKILL.md))
- SOQL or DML inside loops, including inside helper methods called from a loop
- Triggers or handlers that assume a single record (`Trigger.new[0]`)
- Unbounded queries (no `LIMIT`, no selective `WHERE`)
- Missing collections or maps for lookups, or repeated queries for the same data

**Security** ([principle-user-mode-security](../principle-user-mode-security/SKILL.md), [principle-no-hard-coded-ids](../principle-no-hard-coded-ids/SKILL.md))
- Missing `with sharing` or `inherited sharing` declarations, or `without sharing` without a stated reason
- Dynamic SOQL built from unescaped input (use bind variables, or an allowlist plus `String.escapeSingleQuotes`)
- Missing CRUD and FLS enforcement. Prefer `WITH USER_MODE` and `AccessLevel.USER_MODE`. Flag `WITH SECURITY_ENFORCED` as a Suggestion to modernize. User-facing entry points that call a system-mode selector must call `.userMode()`.
- `@AuraEnabled` or `@InvocableMethod` methods that trust client-supplied Ids or filters
- Hard-coded record Ids, credentials, or endpoints

**Triggers** ([principle-logic-less-triggers](../principle-logic-less-triggers/SKILL.md))
- More than one trigger on the same object
- Any logic in a trigger body other than `new MetadataTriggerHandler().run();` (TAF projects) or a single handler call (non-TAF projects)
- A TAF action class with no matching `Trigger_Action` metadata record, or a record pointing at a missing class
- Action classes that do more than one job, or are not named `TA_<Object>_<Purpose>`
- Recursion not guarded. Mixed DML (setup and non-setup objects) risks. Callouts after DML in the same transaction.

**Queries** ([principle-selector-only-soql](../principle-selector-only-soql/SKILL.md))
- Inline SOQL in services, controllers, or action classes where a `SOQL_<Object>` selector exists or should exist
- String-concatenated SOQL
- Selector filter methods that return a list instead of the selector

**Logging and errors** ([principle-log-with-nebula](../principle-log-with-nebula/SKILL.md))
- `System.debug` on production paths
- An entry point (`@AuraEnabled`, REST, batch, queueable, invocable) with no `Logger.saveLog()`, more than one, or one outside `finally` where an exception can escape
- A TAF action class that calls `Logger.saveLog()`, or a TAF object with logging but no single per-transaction save point
- Empty catch blocks, or exceptions swallowed without logging or rethrowing
- Secrets or personal data in log messages

**Callouts** ([principle-callouts-through-named-credentials](../principle-callouts-through-named-credentials/SKILL.md))
- An `HttpRequest` built outside the API client class, or a callout from a service, controller or trigger action directly
- An endpoint that isn't `callout:<NamedCredential>`, or a token, API key or password in code, labels or settings
- No explicit timeout
- A callout after DML in the same transaction, or a synchronous or `@future` callout reachable from a trigger
- A response body parsed without checking the status code
- Automatic retries of a POST, or retries looping inside one transaction
- Logging that passes every request header, or logs an `Authorization` value
- A client test with no 4xx or 5xx case

**Design** ([principle-inject-to-mock](../principle-inject-to-mock/SKILL.md))
- Collaborators constructed inside methods, so they can't be mocked
- `Test.isRunningTest()` branches in production code
- Classes that mix layers (queries, business rules, and UI concerns in one class)

**Tests** ([principle-test-behavior](../principle-test-behavior/SKILL.md))
- Assertions present and meaningful (not just coverage)
- Bulk test (200+ records), negative path, and permission-context (`System.runAs`) tests
- `SeeAllData=true` avoided, and test data created via a factory or `@TestSetup`
- Services tested with mocks (Apex Mockery, `SOQL.mock`). Triggers tested with real DML through the trigger.

## Output format

Use this format. The `lwc-review` and `flow-review` skills use the same one.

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

Critical means it breaks in production or exposes data: a governor limit at 200 records, a security hole, or a missing trigger registration. Warning means it violates a principle and will cost later. Suggestion covers the rest.

Do not modify code unless asked. If something cannot be verified from the code alone (for example org-level sharing settings, or whether a package is installed in the org), say so rather than guessing.
