---
name: principle-inject-to-mock
description: Apply when designing an Apex service or domain class, or when reaching for Test.isRunningTest(). Pass dependencies in so Apex Mockery can stub them.
---

# Inject to mock

A class receives its collaborators (selectors, other services, HTTP clients) through its constructor or a settable field typed as an interface or virtual class. It does not construct them inside methods. Tests then swap in Apex Mockery stubs and run without the database.

**Check**
- No `new SomeService()` or `new SOQL_Account()` inside business methods. A default constructor may build the real collaborators, with a second constructor or a `@TestVisible` field for injection.
- Collaborators are typed as interfaces or `virtual` classes, so the Stub API can mock them.
- No `Test.isRunningTest()` branches. Each one means a dependency should be injected.
- Callouts go through an injectable client, so tests never depend on `HttpCalloutMock` ordering inside business logic.
- Apex Mockery class and method names are confirmed against https://github.com/salesforce/apex-mockery before generating test code.

**Reference:** [Apex Mockery](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#5-apex-mockery), [Apex development](../../resources/Salesforce-Development-Best-Practices.md#5-apex-development).
