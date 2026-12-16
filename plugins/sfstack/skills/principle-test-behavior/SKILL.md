---
name: principle-test-behavior
description: Apply when writing, changing, or keeping an Apex or LWC test. Assert observable behavior, and cover the positive, negative, bulk, and permission cases.
---

# Test behavior

A test asserts what a user or caller can observe: field values after DML, returned results, thrown errors, rendered DOM, dispatched events. It fails when that behavior breaks and keeps passing when only internals change. Coverage is a floor, not the goal.

**Check**
- Every test method has at least one `Assert.*` call on an outcome. Tests that only execute code don't count.
- Positive, negative (expected exception), 200-record bulk, and `System.runAs` permission cases exist for each entry point.
- Services and domain classes use mock-based unit tests: Apex Mockery when `apex-mockery` is on, otherwise hand-written stubs ([Project stack](../sf-mode/SKILL.md#project-stack)). Triggers and Flows use real-DML tests that go through the trigger, so the wiring is tested.
- Callout clients are tested against a faked API: HTTP Mock Lib when `http-mock-lib` is on, otherwise `HttpCalloutMock`. Cover a success, a 4xx and a 5xx.
- No `@SeeAllData=true`. Data comes from a test data factory or `@TestSetup`. Dates are relative.
- Async code runs between `Test.startTest()` and `Test.stopTest()`.
- LWC Jest tests cover the loading, empty, error, and success states and the events the component dispatches, through its public interface only.
- Method names describe the scenario and outcome, such as `shouldRejectDuplicate_whenEmailExists`.

**Reference:** [Apex testing](../../resources/Salesforce-Development-Best-Practices.md#apex-testing), [LWC testing](../../resources/Salesforce-Development-Best-Practices.md#lwc-testing).
