---
name: principle-callouts-through-named-credentials
description: Apply when writing or reviewing Apex that makes an HTTP callout. Every callout goes through a client class on a Named Credential, with a timeout, outside uncommitted DML, and async when a trigger starts it.
---

# Callouts through Named Credentials

Every HTTP callout goes through one client class per external API, built on the project's callout base class (`RestClient`), with its endpoint and credentials in a Named Credential. The client sets a timeout, never runs after uncommitted DML, and runs from a Queueable when a trigger starts it. Business code calls the client and never builds an `HttpRequest` itself.

**Check**
- Endpoints are `callout:<NamedCredential><path>`. No URLs, tokens, API keys or passwords in Apex, Custom Labels or Custom Settings. Auth lives in an External Credential, and users get its principal through a permission set.
- Every callout has an explicit timeout (`withTimeout`, or `setTimeout` on a hand-built request). The template's default is 10 seconds and the platform maximum is 120.
- No callout after DML in the same transaction. That throws `You have uncommitted work pending`. Call out first, or move the callout to a Queueable.
- A callout started by a trigger or a record-triggered Flow runs in a Queueable that implements `Database.AllowsCallouts` and has a `Finalizer`, not synchronously and not in `@future`.
- Non-2xx responses are handled: either checked by the caller, or turned into an exception with `throwOnErrorStatus()`. A response is never parsed without checking its status.
- Retries only for idempotent requests (GET, PUT, DELETE), bounded, and never automatic for POST. A retry from a Queueable re-enqueues. It never loops inside one transaction.
- Failures are logged with the request and response details and without secrets ([principle-log-with-nebula](../principle-log-with-nebula/SKILL.md)). Header names to log are allowlisted, never all of them.
- Services take the client injected, so unit tests stub it ([principle-inject-to-mock](../principle-inject-to-mock/SKILL.md)). The client's own tests fake the API with HTTP Mock Lib, or `HttpCalloutMock` when HTTP Mock Lib is off, and cover a success, a 4xx and a 5xx.

**When `rest-client` is off** in `sfstack.json` ([Project stack](../sf-mode/SKILL.md#project-stack)): the rule still applies to whatever callout code the project uses. Only the `RestClient` names change.

**Reference:** [HTTP callouts](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#6-http-callouts), [Integrations](../../resources/Salesforce-Development-Best-Practices.md#integrations).
