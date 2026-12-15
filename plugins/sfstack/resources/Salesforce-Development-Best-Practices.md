# Salesforce Development Best Practices

A practical standards reference covering naming, error handling, Flow, security, Apex, LWC and testing.

## Contents

1. [Naming conventions](#1-naming-conventions)
2. [Error and execution handling](#2-error-and-execution-handling)
3. [Flow best practices](#3-flow-best-practices)
4. [Security principles](#4-security-principles)
5. [Apex development](#5-apex-development)
6. [LWC development](#6-lwc-development)
7. [Unit testing for Apex and LWC](#7-unit-testing-for-apex-and-lwc)
8. [Suggested enforcement stack](#8-suggested-enforcement-stack)

---

## 1. Naming conventions

The goal is that anyone can tell what a component is and does from its name. Pick one convention per org and enforce it with PMD and code review.

| Item | Convention | Example |
|---|---|---|
| Apex class | PascalCase, noun, with a role suffix | `AccountService`, `OpportunitySelector`, `AccountTriggerHandler` |
| Test class | `<Class>Test` | `AccountServiceTest` |
| Batch, Queueable, Schedulable | Suffix with the type | `AccountCleanupBatch`, `SyncOrdersQueueable` |
| Methods | camelCase, starts with a verb | `getActiveAccounts()`, `calculateDiscount()` |
| Variables | camelCase, descriptive (no `a`, `x`, `temp`) | `accountsById`, `isEligible` |
| Constants | UPPER_SNAKE_CASE | `MAX_RETRY_COUNT` |
| Collections | Say what they are | `Map<Id, Account> accountsById`, `Set<Id> ownerIds` |
| Trigger | One per object, `<Object>Trigger` | `AccountTrigger` |
| Custom object / field | `PascalCase__c` API names, with a clear label | `Invoice_Line__c`, `Renewal_Date__c` |
| Custom metadata / settings | `__mdt`, named for purpose | `Integration_Setting__mdt` |
| LWC component | camelCase folder, kebab-case in markup | `accountList` -> `<c-account-list>` |
| LWC handlers | `handle` + event | `handleSave`, `handleRowSelect` |
| LWC custom events | Lowercase, no spaces | `rowselect`, `save` |
| Flow | `Object_TriggerType_Purpose` | `Opportunity_RT_UpdateStageDates` (RT = record-triggered) |
| Flow elements / variables | Prefix by type | `get_Account`, `dec_IsHighValue`, `var_AccountId`, `col_Contacts` |
| Permission set | Function-based, not person-based | `Sales_Operations_Access` |
| Test methods | Describe scenario and outcome | `shouldRejectDuplicate_whenEmailExists()` |

General rules:

- Avoid abbreviations unless they are universal (`Id`, `URL`).
- Don't encode types in names (no Hungarian notation) in Apex, except the Flow prefixes above.
- Keep a project prefix or namespace for packaged or shared components.
- Document the convention in a short engineering standards page in the repo.

---

## 2. Error and execution handling

### Apex

- Catch specific exceptions first (`DmlException`, `QueryException`, `CalloutException`), then `Exception` as a last resort. Never use an empty catch block.
- Don't swallow errors. Log them, rethrow them, or return a meaningful result.
- Create custom exceptions per domain, such as `class OrderServiceException extends Exception`.
- Use partial-success DML where it fits: `Database.insert(records, false)`, then inspect each `SaveResult` and its `getErrors()`. Use all-or-nothing DML when consistency matters.
- Use `Savepoint` and `Database.rollback` when part of a transaction can fail.
- Use `record.addError()` in triggers to show validation errors on the record or field.
- In LWC-facing (`@AuraEnabled`) methods, wrap and throw `AuraHandledException` with a user-safe message. Log the technical detail separately.
- Callouts:
  - Set timeouts.
  - Check status codes.
  - Handle null or malformed responses.
  - Use Named Credentials.
  - Add retry with a cap for transient failures.
- Async errors:
  - Batch: implement `Database.RaisesPlatformEvents` and use `finish()` for reporting.
  - Queueable: use a `Finalizer` to catch uncaught failures.
- Use a central logging framework (Nebula Logger or a custom log object plus platform events). Platform events survive a transaction rollback, so the log isn't lost.
- Be careful with `System.debug` in production because it is not durable.
- Fail fast on bad input with guard clauses.

### Flow

- Add a Fault path to every element that can fail: Get Records, DML, Apex actions, callouts.
- Fault paths should log to a custom object or platform event, notify the right person or queue, and show a friendly message in screen flows.
- Use `{!$Flow.FaultMessage}` in the log.
- Add a subflow or Apex action for reusable error handling.
- Configure Flow error emails (Process Automation Settings) so admins are notified of unhandled errors.

### LWC

- Use `try/catch` around imperative Apex calls.
- Use `@wire` error handling (the `error` property).
- Show errors with `lightning-messages`, `ShowToastEvent`, or an inline error panel.
- Use a shared `reduceErrors` utility (from `lwc-recipes`) to flatten the different error shapes.
- Never expose stack traces to users.

---

## 3. Flow best practices

- **Pick the right tool.**
  - Flow is the default for declarative automation. Process Builder and Workflow Rules are retired or legacy and shouldn't be used for new work.
  - Use Apex when logic is complex, high-volume, or needs fine control.
  - Use before-save flows for same-record field updates. They are about 10x faster and need no DML.
  - Use after-save flows when you need related records, callouts, or actions.
- **One record-triggered flow per object per trigger context** where practical, with entry conditions, or use the Trigger Actions Framework to orchestrate Flow and Apex in order.
- **Bulkify.** No DML, Get Records, or subflow calls inside loops.
  - Collect records into a collection variable inside the loop.
  - Do one DML or Get Records outside it.
- Add precise entry conditions, and use "only when a record is updated to meet the conditions" to avoid re-firing.
- Prevent recursion and loops.
  - Check that a field actually changed (`$Record__Prior`).
  - Use an "already processed" guard.
- Make flows modular.
  - Build subflows for reusable logic.
  - Use input and output variables.
  - Use clear descriptions on every element and flow.
- Avoid hard-coded IDs. Use Custom Metadata, Custom Labels, or Get Records on `RecordType` and `Queue` by DeveloperName.
- Respect governor limits.
  - Watch the SOQL, DML, and CPU budgets, especially when flows run alongside triggers.
  - Use scheduled paths or async paths for heavy work.
- Security:
  - Record-triggered flows run in system context by default. Be deliberate about that.
  - Screen flows run in user context by default.
  - Check "run in system mode" settings before enabling.
- Version control and testing.
  - Keep flows in source control (metadata).
  - Use Flow Tests (record-triggered flows) and debug runs.
  - Activate only after testing in a sandbox.
- Keep flows readable.
  - Use consistent layout.
  - Avoid mega-flows.
  - Remove unused variables.
  - Prefer Decision elements over deeply nested logic.

---

## 4. Security principles

### Access model (least privilege)

- Start with the most restrictive org-wide defaults, then open up with roles, sharing rules, and teams.
- Use Permission Sets and Permission Set Groups. Keep profiles minimal. Salesforce is retiring permissions on profiles.
- Never rely on "View All Data" or "Modify All Data" for normal users.

### Apex enforcement

- Respect sharing. Use `with sharing` by default. Use `inherited sharing` for utility and service classes. Use `without sharing` only with a documented reason.
- Enforce CRUD and FLS:
  - `WITH USER_MODE` in SOQL and `Database.insert(records, AccessLevel.USER_MODE)` in DML are the modern approach.
  - `WITH SECURITY_ENFORCED` is older.
  - `Security.stripInaccessible()` is useful for sanitizing records.
- Prevent SOQL injection.
  - Use bind variables (`:var`).
  - If you must build dynamic SOQL, use `String.escapeSingleQuotes()` and allowlist field and object names.
- Never hard-code credentials, tokens, or secrets. Use Named Credentials, External Credentials, or protected Custom Metadata.
- Restrict `@AuraEnabled` and `@InvocableMethod` exposure.
  - Validate inputs server-side.
  - Never trust client-supplied IDs or filters.
- Use `global` sparingly. It matters only for managed packages.

### LWC and web security

- Rely on Lightning Web Security (LWS). Avoid raw `innerHTML` and `lwc:dom="manual"` with untrusted data.
- Use `lightning-formatted-rich-text` for sanitized HTML.
- Don't bypass CSP. Declare Trusted URLs explicitly.

### Integrations

- Use OAuth with connected apps or external client apps.
- Use scoped integration users with dedicated permission sets.
- Use IP restrictions where appropriate.
- Enable MFA, which is mandatory.
- Verify webhook signatures.

### Data protection and governance

- Use Shield (Platform Encryption, Event Monitoring, Field Audit Trail) where compliance requires it.
- Avoid logging PII.
- Use Setup Audit Trail and run the Health Check periodically.
- Run security scans (Code Analyzer, PMD) in CI, and Salesforce Security Review if you package.

---

## 5. Apex development

- **Bulkification.** Every trigger and method must handle 200 records.
  - No SOQL or DML inside loops.
  - Query once, use maps for lookups: `Map<Id, Account> accountsById = new Map<Id, Account>(queryResults)`.
- **One trigger per object, logic-less.** The trigger delegates to a handler or domain class.
  - Frameworks: Trigger Actions Framework, fflib.
  - Control order explicitly and support bypass flags for data loads.
- **Separation of concerns.**
  - Selector: SOQL.
  - Domain: record-level rules.
  - Service: business logic and orchestration.
  - Controller: thin, entry points only.
  - Unit of Work: batched DML.
  - Use fflib for large orgs, or a lighter version of the same layering.
- Governor limits awareness.
  - Check `Limits.getQueries()` only for diagnostics, not as control flow.
  - Use selective queries with indexed fields, `LIMIT`, and only the fields you need.
  - Avoid over-querying. Pulling many unused fields adds heap cost.
- Choose async deliberately.
  - Queueable is the default.
  - Batch is for very large volumes.
  - `@future` is legacy.
  - Platform Events and Change Data Capture are for decoupling.
- Configuration over code.
  - Use Custom Metadata and Custom Labels instead of hard-coded values.
  - Avoid hard-coded IDs and record type names.
- Write readable code.
  - Methods should be short and single-purpose.
  - Use early returns.
  - Prefer small named methods over long comment blocks.
  - Use ApexDoc (`/** */`) on public APIs.
- Use `Test.isRunningTest()` sparingly. It is a smell that the code needs dependency injection.
- Use dependency injection or interfaces for callouts and external services so they can be mocked.
- Handle null safely with `?.`, `??`, and `String.isBlank()`.
- Use `Map` / `Set` for deduplication and lookups, and `Schema` describe methods rather than hard-coded strings where reasonable.
- Static analysis and formatting.
  - Run PMD or Salesforce Code Analyzer in CI.
  - Use Prettier for formatting.
  - Keep API versions current and consistent.
- Avoid common anti-patterns:
  - Recursion without guards.
  - SOQL in loops.
  - `without sharing` by default.
  - Business logic in triggers.
  - Giant "god" classes.
  - Mixing setup and non-setup DML (the mixed-DML error).

---

## 6. LWC development

- **Component design.**
  - Build small, single-purpose components.
  - Compose them: parent-to-child through `@api` properties, child-to-parent through custom events.
  - Use the Lightning Message Service for components that aren't related.
- **Data access.**
  - Prefer Lightning Data Service wire adapters (`getRecord`, `getFieldValue`, `createRecord`, `updateRecord`). They are cached and security-aware, and need no Apex.
  - Use `lightning-record-form`, `record-edit-form`, and `record-view-form` for standard CRUD.
  - Use Apex only for complex queries or logic. Use `@wire` with `cacheable=true` for reads and imperative calls for writes.
- **Performance.**
  - Avoid unnecessary re-renders and heavy work in getters.
  - Use `lwc:if` (not the older `if:true`) and `for:each` with a stable `key`.
  - Lazy-load with conditional rendering and dynamic imports.
  - Paginate or virtualize large lists.
  - Debounce user input handlers.
- **Reactivity.** All fields are reactive. For objects and arrays, reassign a new copy (`this.items = [...this.items, newItem]`) to be safe.
- **Styling.**
  - Use SLDS and styling hooks. Don't hard-code colors or fonts.
  - Use CSS custom properties so themes work.
  - Keep CSS scoped to the component.
- **Accessibility.** Use semantic markup, labels, ARIA attributes, keyboard support, and sufficient contrast. Salesforce treats WCAG as a baseline.
- **Events.**
  - Name custom events in lowercase.
  - Pass minimal data in `detail`.
  - Use `bubbles` and `composed` only when needed.
- **Lifecycle.**
  - Use `connectedCallback` for setup and `disconnectedCallback` to clean up listeners and subscriptions.
  - Avoid DOM access in `constructor`.
  - Use `renderedCallback` carefully and guard against loops.
- **Tooling and structure.**
  - Use ESLint with `@salesforce/eslint-config-lwc`.
  - Use Prettier.
  - Share code via utility modules (`c/utils`), not copy-paste.
  - Use Custom Labels for all user-facing text (i18n).
  - Use `@salesforce/schema` imports instead of string field names.
- **Security.** No `innerHTML` with untrusted data, use LWS-compatible libraries, and validate on the server.

---

## 7. Unit testing for Apex and LWC

### Apex testing

- Coverage:
  - 75% is the deployment minimum, but treat it as a floor, not a goal.
  - Aim for 90% or higher on business logic.
  - Test behavior, not lines.
- Always include assertions.
  - Use `Assert.areEqual`, `Assert.isTrue`, `Assert.fail`, and `Assert.isNotNull` (the newer `Assert` class). They have clear messages.
  - Avoid tests that only run code with no assertions.
- Cover:
  - Positive cases.
  - Negative cases (expected exceptions).
  - Bulk cases (200+ records).
  - Boundary conditions.
  - Different user contexts, using `System.runAs()` with permission sets to prove security.
- Test data:
  - Create your own data. Don't use `@SeeAllData=true`, apart from the rare cases that require it.
  - Use a Test Data Factory or builder, and `@TestSetup` for shared data.
- Isolate and mock.
  - Use `HttpCalloutMock` for callouts.
  - Use the Stub API, Apex Mockery, or fflib ApexMocks for dependencies. Mockery is faster because it avoids DML.
- Async code: wrap it in `Test.startTest()` and `Test.stopTest()`, which forces async to complete. This also gives fresh governor limits for the code under test.
- Test triggers and flows through DML on records, not just through direct handler calls, so you test the wiring.
- Keep tests independent and order-agnostic. They should be deterministic, with no reliance on org data, time zones, or hard-coded dates. Use relative dates.
- Run tests in CI on every pull request, with a quality gate on pass rate and coverage. Use `sf apex run test` with `--code-coverage`.

### LWC testing

- Use **Jest** with `@salesforce/sfdx-lwc-jest`. Run with `npm run test:unit`.
- Use `createElement`, append to `document.body`, and clean up in `afterEach` (clear the DOM and mocks).
- Test through the public interface: `@api` properties in, rendered output and dispatched events out. Don't test private internals.
- Mock the platform.
  - Wire adapters: use `@salesforce/sfdx-lwc-jest` wire test utils (`registerLdsTestWireAdapter`, `emit`, `error`).
  - Apex methods: `jest.mock('@salesforce/apex/MyClass.myMethod', () => ({ default: jest.fn() }), { virtual: true })`.
  - Labels, schema, and navigation can be mocked the same way.
- Handle async rendering. Await a flushed promise (`await Promise.resolve()`) after changes before asserting on the DOM.
- Cover rendering states: loading, empty, error, success. Cover user interactions: click, input change, and event dispatch (`element.dispatchEvent(new CustomEvent(...))`).
- Add accessibility checks with `@sa11y/jest` where possible.
- Keep tests small and readable, and use snapshot tests sparingly (they're brittle).

### End-to-end (optional layer)

UTAM or WebdriverIO for critical user journeys. Keep these few, since they are slow and brittle.

---

## 8. Suggested enforcement stack

- Source control with pull-request reviews.
- CI that runs `sfdx-git-delta` for deploys, Apex tests, Jest, PMD or Code Analyzer, ESLint, and Prettier.
- Scratch orgs or sandboxes for validation.
- A written engineering standards page in the repo, so the conventions above apply consistently across the team.
