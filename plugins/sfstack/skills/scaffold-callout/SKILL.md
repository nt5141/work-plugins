---
name: scaffold-callout
description: Generate an HTTP callout client for an external API - the RestClient base class (if missing), an <Api>Client subclass with typed operations, Named Credential and External Credential metadata stubs, and tests with HTTP Mock Lib. Use when Apex needs to call an external REST API.
---

# Scaffold a callout client

Inputs: the API name in PascalCase (`Weather`), the Named Credential developer name (`Weather_API`), and the operations. Each operation is a verb, a path, the query parameters, and the request and response shapes, as a sample JSON or a field list. Ask for any that are missing.

## 1. Prechecks (stop on any failure)

1. **Project stack.** Settle `rest-client`, `http-mock-lib`, `nebula-logger` and `apex-mockery` per [Project stack](../sf-mode/SKILL.md#project-stack). If `rest-client` is off, stop: "rest-client is off in sfstack.json". Use `rest-client`'s `className` as the base class name (default `RestClient`).
2. **Base class.** If the base class already exists, reuse it as is. Never overwrite it. When it isn't the sfstack template (`install: existing`), read its public and protected methods and use those names in step 3.
3. **Existing client.** If `<Api>Client.cls` exists, add the new operations to it. Never create a second client for the same API.
4. **Trigger path.** If the caller is a trigger action, a trigger handler or a record-triggered Flow, the callout can't run there. Generate a Queueable that implements `Database.AllowsCallouts` and attaches a `Finalizer`, and have the trigger enqueue it ([principle-callouts-through-named-credentials](../principle-callouts-through-named-credentials/SKILL.md)).
5. **API version.** Read `sourceApiVersion` from `sfdx-project.json`. Use it in every `-meta.xml`.

## 2. Base class (only if missing)

Copy from the plugin's [callout templates](../../resources/callout/README.md):

- `RestClient.cls` and its `-meta.xml`.
- **The Nebula marker.** If `nebula-logger` is on, delete only the `// sfstack:nebula:begin` and `// sfstack:nebula:end` lines. If it's off, delete those lines and everything between them. With namespace `Nebula`, prefix `Logger` and `LogEntryEventBuilder` with `Nebula.`.
- **Tests.** Always copy `RestClientTest.cls` (request building, query encoding, timeouts, header redaction). Add `RestClientHttpMockTest.cls` when `http-mock-lib` is on, otherwise `RestClientCalloutMockTest.cls`. Add `RestClientLoggingTest.cls` when `nebula-logger` is on. With `http-mock-lib` namespace `btcdev`, write every `HttpMock` type as `btcdev.HttpMock`. With `nebula-logger` namespace `Nebula`, write `Nebula.Logger` and the `Nebula__` prefix on `LogEntry__c` and its fields in `RestClientLoggingTest`.
- **Rename.** If `className` isn't `RestClient`, rename the class and every reference.

## 3. Client

`classes/<Api>Client.cls`:

```apex
public with sharing class WeatherClient extends RestClient {
  public WeatherClient() {
    super('Weather_API');
    throwOnErrorStatus();
  }

  public Forecast getForecast(String city) {
    HttpResponse response = get('/forecast', new Map<String, String>{ 'city' => city });
    return (Forecast) JSON.deserialize(response.getBody(), Forecast.class);
  }

  public class Forecast {
    public Decimal temperature;
    public String summary;
  }
}
```

Rules:

- One public method per operation, named for what it does (`getForecast`, `createOrder`), taking and returning typed inner classes. Callers never see `HttpResponse`.
- **Status.** Choose how errors surface. Either the constructor calls `throwOnErrorStatus()`, or each method checks the status before parsing. Never deserialize a body without knowing it's a 2xx.
- Request bodies come from `JSON.serialize(request, true)` (drop nulls). Response classes declare only the fields callers read. Use `JSON.deserialize` for typed classes, and `JSON.deserializeUntyped` only when the shape varies.
- A reserved word as a JSON key (`number`, `date`, `type`) can't be an Apex field name. Rename it in the JSON before deserializing, and note it in a comment.
- The client has no business logic, queries or DML. Services hold the rules and take the client injected ([principle-inject-to-mock](../principle-inject-to-mock/SKILL.md)).
- Override the timeout with `withTimeout(ms)` in the constructor only when the API needs more than 10 seconds.
- Failure logs keep only allowlisted response headers (`Content-Type`, `Retry-After`, `X-Request-Id`). If the API returns another header worth logging that carries no secret, add its name to `responseHeadersToLog` in the constructor. Add request headers that carry secrets to `sensitiveHeaders`.

## 4. Named Credential and External Credential

Generate metadata stubs with placeholders and no secrets. Both deploy as is (checked in a scratch org, API 68.0).

`externalCredentials/<Api>.externalCredential-meta.xml`, using the auth protocol the user names (`Custom`, `OAuth`, `AwsSv4`, `JWT`):

```xml
<?xml version="1.0" encoding="UTF-8"?>
<ExternalCredential xmlns="http://soap.sforce.com/2006/04/metadata">
    <authenticationProtocol>Custom</authenticationProtocol>
    <externalCredentialParameters>
        <parameterGroup>Default</parameterGroup>
        <parameterName>Default</parameterName>
        <parameterType>NamedPrincipal</parameterType>
        <sequenceNumber>1</sequenceNumber>
    </externalCredentialParameters>
    <label><Api></label>
</ExternalCredential>
```

`namedCredentials/<Api>_API.namedCredential-meta.xml`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<NamedCredential xmlns="http://soap.sforce.com/2006/04/metadata">
    <allowMergeFieldsInBody>false</allowMergeFieldsInBody>
    <allowMergeFieldsInHeader>false</allowMergeFieldsInHeader>
    <calloutStatus>Enabled</calloutStatus>
    <generateAuthorizationHeader>true</generateAuthorizationHeader>
    <label><Api> API</label>
    <namedCredentialParameters>
        <parameterName>Url</parameterName>
        <parameterType>Url</parameterType>
        <parameterValue>https://REPLACE-ME.example.com</parameterValue>
    </namedCredentialParameters>
    <namedCredentialParameters>
        <externalCredential><Api></externalCredential>
        <parameterName>ExternalCredential</parameterName>
        <parameterType>Authentication</parameterType>
    </namedCredentialParameters>
    <namedCredentialType>SecuredEndpoint</namedCredentialType>
</NamedCredential>
```

Tell the user that:

- the base URL and secrets go in Setup, not in the repo;
- a permission set must grant access to the External Credential principal, or callouts fail with an auth error;
- Named Credentials replace Remote Site Settings, so none is needed.

## 5. Tests

`classes/<Api>ClientTest.cls`, with one test per operation for each of:

- **Success.** A 200 response with a realistic body parses into the typed result. Assert on the result's fields.
- **Client error.** A 4xx surfaces the way step 3 chose: an exception with the status, or the documented result.
- **Server error.** A 5xx behaves the same way.

With `http-mock-lib` on:

```apex
new HttpMock().whenGetOn('/forecast').body('{"temperature":21.5,"summary":"Sunny"}').statusCodeOk().mock();
```

To assert on the request sent, use `HttpMock.requestsTo(<full endpoint>)`. With `http-mock-lib` off, use one `HttpCalloutMock` inner class per response shape and `Test.setMock`.

With `apex-mockery` on, add one example to the test of the service that uses the client, stubbing `<Api>Client` (confirm the Apex Mockery names against https://github.com/salesforce/apex-mockery first). Stub the client class directly. It needs no interface.

Follow [principle-test-behavior](../principle-test-behavior/SKILL.md).

## 6. Check before handing back

- Format the new and changed files with [prettier-apex](../prettier-apex/SKILL.md).
- Run [verify-in-org](../verify-in-org/SKILL.md). The Named Credential stub deploys with its placeholder URL. Tests never make a real callout.
- No URL, token or `HttpRequest` built outside the client remains in the classes you touched ([principle-callouts-through-named-credentials](../principle-callouts-through-named-credentials/SKILL.md)).

**Reference:** [HTTP callouts](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#6-http-callouts).
