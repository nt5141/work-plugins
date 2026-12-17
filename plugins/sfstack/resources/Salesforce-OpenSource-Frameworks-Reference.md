# Salesforce Open-Source Frameworks: Reference

Reference for a plugin (for example `sfstack`) to cite when generating, reviewing or scaffolding Salesforce code.
Compiled 2026-12-15, with HTTP callouts added 2026-12-17. Links and descriptions were checked by web search that day. Package version IDs, star counts and release numbers change often, so a plugin should read them from the source repo and never hard-code them.

## Contents

1. [Quick selection guide](#1-quick-selection-guide)
2. [Trigger Actions Framework](#2-trigger-actions-framework)
3. [Nebula Logger](#3-nebula-logger)
4. [SOQL Lib](#4-soql-lib)
5. [Apex Mockery](#5-apex-mockery)
6. [HTTP callouts](#6-http-callouts)
7. [How they fit together](#7-how-they-fit-together)
8. [Plugin guidance (rules a plugin can apply)](#8-plugin-guidance)
9. [Verification notes and gaps](#9-verification-notes-and-gaps)

---

## 1. Quick selection guide

| Need | Framework | Replaces / avoids |
|---|---|---|
| Orchestrate trigger logic and Flows in a set order, with bypass | Trigger Actions Framework (TAF) | One giant handler class per object; competing Flows and triggers |
| Logging across Apex, LWC, Flow and integrations | Nebula Logger | `System.debug` in production; ad hoc log objects |
| Fluent SOQL building and a selector layer | SOQL Lib | Hand-built dynamic SOQL strings; heavy fflib selectors |
| Unit-test mocking with the Apex Stub API | Apex Mockery | DML-heavy tests; hand-rolled stubs |
| HTTP callouts to external APIs | `RestClient` base class (generated from Apex Recipes) on Named Credentials | Hard-coded endpoints and tokens; copy-pasted `HttpRequest` code |
| Faking HTTP responses in tests | HTTP Mock Lib | One `HttpCalloutMock` class per test |

All of them are native Apex or metadata and have no external runtime dependencies. A project picks which ones it uses with `/sfstack:sf-setup`.

---

## 2. Trigger Actions Framework

| | |
|---|---|
| **Purpose** | Partition, order and bypass record-triggered automation (Apex and Flow) per object and trigger context, using custom metadata. |
| **Author** | Mitch Spano |
| **Repo** | https://github.com/mitchspano/trigger-actions-framework (earlier name and URL: `mitchspano/apex-trigger-actions-framework`, still referenced widely) |
| **Documentation** | https://mitchspano.com/trigger-actions-framework |
| **License** | Apache-2.0 |
| **Language** | Apex, custom metadata, Flow |
| **Related** | Trigger Actions Explorer (community tool): https://dschibster.github.io/apex-trigger-actions-explorer/ |
| **Talks** | Salesforce Developers Podcast ep. 87: https://developer.salesforce.com/podcast/2021/06/episode-87-trigger-actions-framework-with-mitch-spano ; Apex Hours: https://www.apexhours.com/trigger-actions-framework/ |

### Core concepts

- **One trigger per object**, containing only a call to the framework's handler (`MetadataTriggerHandler`) in every context.
- **sObject Trigger Setting** (custom metadata): registers an object as managed by the framework.
- **Trigger Action** (custom metadata): one record per action, which defines:
  - the object and trigger context (before insert, after update and so on),
  - the Apex class name, or a Flow API name,
  - the execution order,
  - bypass and activity flags.
- **Action classes** implement one or more context interfaces, such as `TriggerAction.BeforeInsert` and `TriggerAction.AfterUpdate`. Each class does one job (single responsibility).
- **Flows as actions.** A Flow can be invoked by name and ordered alongside Apex actions.
- **Bypass.** Actions can be skipped globally, per object, per action, or by permission, which is useful for data loads and migrations.
- Recursion control exists, but some forks and alternatives leave it to each action. Confirm current behavior in the docs before relying on it.

### Minimal shape (illustrative)

```apex
// AccountTrigger.trigger: the only code in the trigger
trigger AccountTrigger on Account (
    before insert, after insert, before update, after update,
    before delete, after delete, after undelete
) {
    new MetadataTriggerHandler().run();
}
```

```apex
// One small, single-purpose action class.
// TAF interfaces take List<SObject> (checked against TriggerAction.cls on 2026-12-15), so cast inside.
public with sharing class TA_Account_SetDefaults implements TriggerAction.BeforeInsert {
    public void beforeInsert(List<SObject> triggerNew) {
        for (Account acc : (List<Account>) triggerNew) {
            if (acc.Rating == null) { acc.Rating = 'Cold'; }
        }
    }
}
```

Then create a **Trigger Action** custom metadata record: object `Account`, context `Before Insert`, Apex class `TA_Account_SetDefaults`, and an order number.

### Naming and structure conventions (recommended for plugin output)

- Class name: `TA_<Object>_<Purpose>`, for example `TA_Opportunity_ValidateStage`.
- Test class: `TA_<Object>_<Purpose>Test`.
- Order numbers with gaps (10, 20, 30) so actions can be inserted later.
- Keep actions bulk-safe and free of SOQL and DML in loops.

### When to use / not use

- Use: any org with more than a couple of automations per object, or a mix of Flow and Apex.
- Skip: a single trivial trigger in a small org. A plain handler is enough.

---

## 3. Nebula Logger

| | |
|---|---|
| **Purpose** | Native logging and observability for Apex, Lightning components (LWC and Aura), Flow, OmniStudio and integrations. |
| **Author** | Jonathan Gillespie (jongpie), with community contributors |
| **Repo** | https://github.com/jongpie/NebulaLogger |
| **Wiki (primary docs)** | https://github.com/jongpie/NebulaLogger/wiki |
| **API docs** | https://jongpie.github.io/NebulaLogger/ |
| **License** | MIT |
| **Language** | Apex, LWC, Flow, custom objects |
| **Talks** | Salesforce Developers Podcast ep. 142: https://developer.salesforce.com/podcast/2022/09/episode-142-nebula-logger-with-jonathan-gillespie |
| **Articles** | https://www.salesforceben.com/easily-debug-salesforce-using-nebula-logger/ ; https://www.salesforceben.com/how-to-debug-salesforce-flow-apex-and-lwc-with-nebula-logger/ |

### Core concepts

- **Event-driven.** Log entries are published as a platform event (`LogEntryEvent__e`). The platform event is delivered even when the transaction rolls back, so error logs survive failures.
- **Stored in custom objects** (`Log__c`, `LogEntry__c`, tags and so on) with a Logger Console app for viewing.
- **Logging levels:** ERROR, WARN, INFO, DEBUG, FINE, FINER, FINEST. Controlled by settings (`LoggerSettings__c`) per org, profile or user.
- **Plugin framework.** Extend behavior with Apex or Flow plugins, for example Slack notifications or external log forwarding. The wiki describes a `Callable`-based implementation. Check the minimum version in the wiki.
- **Two packaging options:**
  - Unlocked package (no namespace): faster release cadence, customizable.
  - Managed package (namespace `Nebula`): upgrade-safe, but some features differ (the wiki notes Salesforce Topics tagging and the plugin framework aren't available in the managed package).
  - Comparison: https://github.com/jongpie/NebulaLogger/wiki/Unlocked-vs-Managed-Package

### Install

Read the current package version ID (`04t...`) from the README, because it changes with every release:

```bash
sf package install --wait 20 --security-type AdminsOnly --package <04t_PACKAGE_VERSION_ID>
```

After install, assign the right permission set to each persona (admin, log viewer, log creator, end user). The names and meanings are in the wiki.

### Usage patterns (illustrative)

```apex
Logger.info('Starting account sync').setRecordId(acc.Id);
try {
    // ... work ...
} catch (Exception ex) {
    Logger.error('Account sync failed', ex).setRecordId(acc.Id);
    throw ex;
} finally {
    Logger.saveLog(); // always flush at the end of the entry point
}
```

- In Apex: use `Logger.<level>(...)`, then call `Logger.saveLog()` once at the entry point (trigger handler, controller, batch `execute`, queueable).
- In LWC: import the `logger` component and use `getLogger()`; call `saveLog()` when done.
- In Flow: use the Logger invocable actions (Add Log Entry, Save Log).

### Guidance

- Never log secrets, tokens or unnecessary PII.
- Tune logging levels per environment (lower in production, higher in sandboxes).
- Set log retention and scheduled cleanup (a batch is included).
- Platform event volume counts against limits, so avoid logging inside tight loops.

---

## 4. SOQL Lib

| | |
|---|---|
| **Purpose** | Functional, fluent SOQL building and a reusable selector layer in Apex. Built as a lighter alternative to fflib Selectors. |
| **Author** | Beyond the Cloud (part of the "Apex Fluently" library suite) |
| **Repo** | https://github.com/beyond-the-cloud-dev/soql-lib |
| **Documentation** | https://soql.beyondthecloud.dev/ |
| **License** | MIT (the repo asks that original classes keep the Beyond The Cloud copyright mark) |
| **Language** | Apex |

### Core concepts

- **Three modules** (per the docs overview):
  - Core `SOQL` module: fluent builder and selectors.
  - A cache module.
  - A mocking and testing module.
  Check the docs for the current module list and class names.
- **Builder:** `SOQL.of(Account.SObjectType)` followed by `with(...)`, `whereAre(...)`, `orderBy(...)`, `setLimit(...)`, then a terminal such as `toList()` or `toObject()`.
- **Selectors:** extend the library's base class to build per-object, reusable query classes (a replacement for fflib selector classes).
- **Security controls:** sharing mode and FLS/CRUD behavior are configurable per query. The library defaults are documented. Confirm them in the docs before depending on them.
- **Query mocking in tests:** replace a query's results by an id, so tests avoid the database (pairs well with Apex Mockery).

### Usage (illustrative)

```apex
// SELECT Id FROM Account
List<Account> accounts = SOQL.of(Account.SObjectType).toList();

// Fields, filters and ordering
List<Account> hot = SOQL.of(Account.SObjectType)
    .with(Account.Id, Account.Name)
    .whereAre(SOQL.Filter.with(Account.Rating).equal('Hot'))
    .orderBy(Account.Name)
    .setLimit(200)
    .toList();
```

### Guidance

- Put every query behind a selector class (`SOQL_Account`) and call it from services, so security rules and mocks live in one place.
- Always use bind variables and the builder's filters, never concatenated user input.
- Select only the fields needed.

---

## 5. Apex Mockery

| | |
|---|---|
| **Purpose** | Lightweight mocking and assertion library built on the Apex Stub API, for fast, decoupled Apex unit tests. |
| **Maintainer** | Salesforce (Ludovic Meurillon and Sebastien Colladon) |
| **Repo** | https://github.com/salesforce/apex-mockery |
| **Intro article** | https://developer.salesforce.com/blogs/2023/06/introducing-apex-mockery-a-unit-test-mocking-library |
| **Podcast** | https://developer.salesforce.com/podcast/2023/10/episode-199-apex-mockery-with-ludovic-meurillon |
| **Apex Stub API reference** | https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_testing_stub_api.htm |
| **License** | BSD-3-Clause |
| **Language** | Apex |
| **Alternative** | fflib ApexMocks (Mockito-inspired, pairs with fflib): https://github.com/apex-enterprise-patterns/fflib-apex-mocks |

### Core concepts

- Built on the **Apex Stub API** (`System.StubProvider`), so no reflection or DML is needed.
- A **spy** records calls to a mocked method. **Expect-style assertions** check the number of calls, the parameters and the order.
- Designed around **arrange / act / assert**, with support for custom matchers.
- Mocks need an **interface or an overridable class** and **dependency injection**. Code that calls `new SomeService()` inside methods can't be mocked, so design for injection.

### How a plugin should generate tests with it

1. Arrange: create the mocks and stubs for the dependencies (selectors, services, HTTP clients) and inject them.
2. Act: call the class under test.
3. Assert on the return value and on the interactions (was the dependency called, how many times, with what arguments).

Read the README for the exact class and method names for the installed version before generating code.

### When to use / not use

- Use for service and domain logic with injected dependencies. These tests run fast because they avoid the database.
- Use real DML tests (Test Data Factory, `@TestSetup`) for triggers, Flows and anything that must prove end-to-end wiring.

---

## 6. HTTP callouts

No popular Apex callout framework is maintained today, so sfstack combines three pieces: a small client base class it generates into the project, HTTP Mock Lib for tests, and Nebula Logger for failures.

### RestClient pattern

| | |
|---|---|
| **Source** | `RestClient` in Salesforce's Apex Recipes: https://github.com/trailheadapps/apex-recipes (`force-app/main/default/classes/Shared Code/RestClient.cls`) |
| **License** | CC0-1.0, so it can be copied and changed freely. sfstack keeps an attribution comment anyway. |
| **sfstack template** | `resources/callout/RestClient.cls`, copied into the project by `scaffold-callout` |

The idea: a `virtual` base class holds a Named Credential name and builds every request as `callout:<NamedCredential><path>`. One subclass per external API (`WeatherClient extends RestClient`) adds a typed method per operation. Services receive the client injected, so tests can stub it.

sfstack's template fixes four problems in the Apex Recipes original, all of which matter for non-Salesforce APIs:

- **PATCH.** The original sends `POST` with `?_HttpMethod=PATCH`, a trick only Salesforce's own REST API understands. The template sends a native `PATCH`.
- **Query strings.** The original URL-encodes the whole query string, which turns `&` and `=` into `%26` and `%3D`. The template takes a `Map<String, String>` and encodes each key and value.
- **Timeout.** The original never sets one, so calls get the platform default. The template defaults to 10 seconds, adjustable up to the 120-second platform maximum.
- **Trailing slash.** The original forces a `/` onto every path, which some APIs reject. The template sends the path as given.

Endpoints and secrets come from a Named Credential backed by an External Credential. Legacy Named Credentials (with the auth on the credential itself) are deprecated. Users get access to the External Credential's principal through a permission set.

### HTTP Mock Lib

| | |
|---|---|
| **Purpose** | Fluent `HttpCalloutMock` for tests: stub several endpoints and methods in one line each. |
| **Author** | Beyond the Cloud (part of the Apex Fluently suite, the SOQL Lib authors) |
| **Repo** | https://github.com/beyond-the-cloud-dev/http-mock-lib |
| **Documentation** | https://httpmock.beyondthecloud.dev |
| **License** | MIT. Each original class keeps its Beyond the Cloud copyright notice. |
| **Install** | Unlocked package with namespace `btcdev` (classes become `btcdev.HttpMock`), or source from `force-app/main/default/classes` with no namespace. Read the package version Id from the repo at install time. |

Usage (API checked against the v1.3.0 source):

```apex
new HttpMock()
    .whenGetOn('/forecast').body('{"temp":21}').statusCodeOk()
    .whenPostOn('/alerts').statusCodeInternalServerError()
    .mock();
```

- Stubbing: `whenGetOn`, `whenPostOn`, `whenPutOn`, `whenPatchOn`, `whenDeleteOn`, `whenTraceOn`, `whenHeadOn`.
- Response: `body(String | Blob | Object)`, `staticResource(name)`, `contentTypeJson()` and the other `contentType*` methods, `statusCodeOk()` and the other `statusCode*` methods, `statusCode(Integer)`, `status(String)`, `header(key, value)`, `throwsException()` / `throwsException(Exception)`. Finish with `mock()`.
- Matching: a request matches the stub whose endpoint is the **longest substring** of the request endpoint, for the same method. So `whenGetOn('/forecast')` matches `callout:Weather_API/forecast?city=Oslo`.
- Several stubs on the same endpoint and method are returned in order, one per call.
- Captured requests: `HttpMock.requestsTo(endpoint)` gives counts (`all()`, `get()`, `post()`, …) and the requests (`captured()`, `last()`, `lastPost()`, …). The key is the full request endpoint.
- An unstubbed method or endpoint throws `HttpMethodNotMockedException` or `HttpEndpointNotMockedException`.

### Nebula Logger for callouts

`LogEntryEventBuilder` has `setHttpRequestDetails(HttpRequest)`, `setHttpRequestDetails(HttpRequest, List<String> headersToLog)` and `setHttpResponseDetails(HttpResponse)` (checked against Nebula's source on 2026-12-17):

```apex
Logger.error('Weather API returned ' + response.getStatusCode())
    .setHttpRequestDetails(request, headerKeysSafeToLog)
    .setHttpResponseDetails(response);
```

- Request headers are logged **only** when named in `headersToLog`, and their values only when the `StoreHttpRequestHeaderValues` Logger parameter is on. Pass only keys that are safe to log.
- `setHttpResponseDetails(HttpResponse)` logs every response header when `StoreHttpResponseHeaderValues` is on, including `Set-Cookie` (seen in a scratch org on 2026-12-17). sfstack's `RestClient` therefore logs a copy of the response that keeps only allowlisted headers (`responseHeadersToLog`).
- Bodies go through Nebula's data masking rules. Add a rule for any secret an API returns in its body.
- The client logs. The entry point saves, once (`Logger.saveLog()`).

### External Services

For an API that publishes an OpenAPI 2 or 3 spec, Salesforce External Services generates Apex classes and Flow actions from the spec, on top of a Named Credential. Prefer it when the spec is good and the API is used from Flow as well as Apex. Use the RestClient pattern when there is no spec, the spec is poor, or you need full control over requests and errors.

### Considered and not adopted

| Library | Last update | Why not |
|---|---|---|
| [HTTPCalloutFramework](https://github.com/rahulmalhotra/HTTPCalloutFramework) | 2021 | Unmaintained. Callout settings in custom metadata duplicate what Named Credentials do. |
| [ffhttp-core](https://github.com/certinia/ffhttp-core) | 2020 | Unmaintained. Built for Certinia's own connectors. |
| [ApexCallouts](https://github.com/jongpie/ApexCallouts) | 2020 | Unmaintained. Throws on every status of 400 or more, leaving callers no choice. |

## 7. How they fit together

```
Trigger -> MetadataTriggerHandler (TAF) -> Action class
                                              |
                                              +-> Service (injected deps)
                                              |      +-> SOQL Lib selector (queries)
                                              |      +-> Nebula Logger (logging)
                                              |      +-> <Api>Client extends RestClient (callouts, via Named Credential)
                                              |
                                  Tests: Apex Mockery mocks the selector and service;
                                         SOQL Lib mocking replaces query results;
                                         HTTP Mock Lib fakes the external API for client tests;
                                         Logger calls are asserted or ignored.
```

- TAF decides when and in what order code runs.
- Action classes stay small and call services.
- Services get their queries from SOQL Lib selectors and log through Nebula Logger.
- Services reach external systems through an injected `<Api>Client`. Callouts started by a trigger run in a Queueable.
- Tests use Apex Mockery for unit tests and a few real-DML tests per trigger.

---

## 8. Plugin guidance

Rules a plugin can apply when generating or reviewing code:

**Triggers**
- Triggers contain only `new MetadataTriggerHandler().run();`. Flag logic inside a trigger body.
- New automation on a TAF-managed object becomes a new action class plus a Trigger Action metadata record. Do not add a new standalone trigger.
- Flag an object with both a TAF setup and a second trigger on the same object.

**Logging**
- Replace `System.debug` in production paths with `Logger.*`.
- Require one `Logger.saveLog()` per entry point, in a `finally` block where an exception can escape.
- Flag logging of sensitive fields.

**Queries**
- Flag SOQL written inline in services or controllers when a selector exists or should exist.
- Flag string-concatenated SOQL.
- Prefer a selector class per object.

**Tests**
- Services and domain classes get Apex Mockery-based unit tests.
- Triggers and Flows get real-DML tests that go through the trigger.
- Tests need assertions, bulk (200 record) cases and `System.runAs` for security cases.

**Callouts**
- Endpoints are `callout:<NamedCredential>`. Flag URLs, tokens and API keys in Apex.
- Every callout has an explicit timeout.
- Flag a callout after DML in the same transaction, and a synchronous callout reachable from a trigger.
- Client tests use HTTP Mock Lib (or `HttpCalloutMock`) and cover a success, a 4xx and a 5xx.

**Scaffolding checklist** for a new object automation:
1. Trigger file (one line of logic).
2. sObject Trigger Setting metadata.
3. Action class and Trigger Action metadata record with order.
4. Selector class (SOQL Lib) if queries are needed.
5. Logger calls in the service layer.
6. Unit test (Apex Mockery) and integration test (real DML).

**Dependencies to declare** in `sfdx-project.json`, with a pinned version, for example:

```json
{
  "packageAliases": {
    "TriggerActionsFramework": "<04t...>",
    "NebulaLogger": "<04t...>"
  }
}
```

Take the real IDs from each project's README at install time.

---

## 9. Verification notes and gaps

- **Verified by search on 2026-12-15:** repository owners and URLs, purposes, licenses and the existence of the docs sites for all four frameworks.
- **Repo move.** The Trigger Actions Framework appears under two repo names (`apex-trigger-actions-framework` and `trigger-actions-framework`). Check which is canonical before pinning, since a plugin that stores the URL will break if GitHub redirects change.
- **Verified against source on 2026-12-15:** TAF `TriggerAction` interface signatures (all take `List<SObject>`), and TAF custom metadata field names (`Trigger_Action__mdt`: `Apex_Class_Name__c`, `Order__c`, `Flow_Name__c`, `Description__c`, `Bypass_Execution__c`, and one `MetadataRelationship` field per context such as `Before_Insert__c`; `sObject_Trigger_Setting__mdt`: `Object_API_Name__c`, `Object_Namespace__c`, `Bypass_Execution__c`). SOQL Lib selector template and mock API (`SOQL.mock(SOQL_<Object>.MOCK_ID).thenReturn(...)`), from the repo's own `.claude/skills/`. SOQL Lib's default is user mode. Its selector template switches to `systemMode(); withoutSharing();`.
- **Verified against source on 2026-12-17:** HTTP Mock Lib v1.3.0 API (`HttpMock.cls`, including `throwsException` and `requestsTo`), its longest-substring endpoint matching and package namespace `btcdev`. Nebula Logger `setHttpRequestDetails` / `setHttpResponseDetails` signatures and header-logging parameters. Apex Recipes `RestClient` behavior (PATCH override, whole-query encoding, no timeout, forced trailing slash) and its CC0-1.0 license.
- **Not verified (written from general knowledge, so confirm in the docs):**
  - other class names in the code samples,
  - the exact Apex Mockery class and method names (this file deliberately gives no code for Mockery),
  - which Nebula Logger features are missing from the managed package,
  - the permission set names.
- **Package IDs and versions** are intentionally absent. They change with every release.
- **Re-check cadence:** review this file whenever a plugin release is cut, or at least every six months.

## Source links

- Trigger Actions Framework: https://github.com/mitchspano/trigger-actions-framework , https://mitchspano.com/trigger-actions-framework
- Nebula Logger: https://github.com/jongpie/NebulaLogger , https://github.com/jongpie/NebulaLogger/wiki , https://jongpie.github.io/NebulaLogger/
- SOQL Lib: https://github.com/beyond-the-cloud-dev/soql-lib , https://soql.beyondthecloud.dev/
- Apex Mockery: https://github.com/salesforce/apex-mockery , https://developer.salesforce.com/blogs/2023/06/introducing-apex-mockery-a-unit-test-mocking-library
- HTTP Mock Lib: https://github.com/beyond-the-cloud-dev/http-mock-lib , https://httpmock.beyondthecloud.dev
- Apex Recipes: https://github.com/trailheadapps/apex-recipes
- Named Credentials: https://developer.salesforce.com/docs/platform/named-credentials/guide
- Apex Stub API: https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_testing_stub_api.htm
