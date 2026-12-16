---
name: principle-inject-to-mock
description: Apply when designing an Apex service or domain class, or when reaching for Test.isRunningTest(). Pass dependencies in so Apex Mockery can stub them.
---

# Inject to mock

A class receives its collaborators (other services, HTTP clients, repositories) through its constructor or a settable field typed as an interface or virtual class. It does not construct them inside methods. Tests then swap in Apex Mockery stubs and run without the database.

**Check**
- No `new SomeService()` inside business methods. A default constructor may build the real collaborators, with a second constructor or a `@TestVisible` field for injection.
- SOQL Lib selectors are the exception. They have a private constructor and a static `query()`, so the Stub API can't mock them and they aren't injected. Call `SOQL_<Object>.query()` directly, and replace results in tests with `SOQL.mock(SOQL_<Object>.MOCK_ID)` ([scaffold-selector](../scaffold-selector/SKILL.md)).
- Collaborators are typed as interfaces or `virtual` classes, so the Stub API can mock them.
- No `Test.isRunningTest()` branches. Each one means a dependency should be injected.
- Callouts go through an injectable client, so tests never depend on `HttpCalloutMock` ordering inside business logic.
- Apex Mockery class and method names are confirmed against https://github.com/salesforce/apex-mockery before generating test code.

**When `apex-mockery` is off** in `sfstack.json` ([Project stack](../sf-mode/SKILL.md#project-stack)): inject the same way. Tests stub collaborators with a hand-written `System.StubProvider` or a small fake class that implements the interface. Don't suggest Apex Mockery. **When `soql-lib` is off,** plain selectors aren't the exception above: inject and stub them like any collaborator.

**Reference:** [Apex Mockery](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#5-apex-mockery), [Apex development](../../resources/Salesforce-Development-Best-Practices.md#5-apex-development).
