# Callout templates

Apex templates that [scaffold-callout](../../skills/scaffold-callout/SKILL.md) copies into a project. They are real, deployable files, formatted with the sfstack [Prettier template](../prettier/.prettierrc). See [HTTP callouts](../Salesforce-OpenSource-Frameworks-Reference.md#6-http-callouts) for why the stack looks like this.

| File | What it is |
|---|---|
| `RestClient.cls` | Base class for callouts through a Named Credential. Adapted from Apex Recipes' `RestClient` (CC0-1.0). Keep the attribution comment. |
| `RestClientTest.cls` | Tests that make no callout: request building, query encoding, timeouts, header redaction. Always copied. |
| `RestClientHttpMockTest.cls` | Callout tests using HTTP Mock Lib. Copied when `http-mock-lib` is on. |
| `RestClientCalloutMockTest.cls` | The same callout tests with a plain `HttpCalloutMock`. Copied when `http-mock-lib` is off. |
| `RestClientLoggingTest.cls` | Proves a failed call is logged without secret request or response headers. Copied when `nebula-logger` is on. |
| `*.cls-meta.xml` | Set `apiVersion` to the project's `sourceApiVersion` when copying. |

## The Nebula marker

`RestClient.logFailure` holds its Nebula Logger calls between two marker lines:

```apex
// sfstack:nebula:begin
...
// sfstack:nebula:end
```

When copying:

- `nebula-logger` on: delete only the two marker lines.
- `nebula-logger` off: delete the marker lines and everything between them. `logFailure` stays as an empty, overridable hook.

## HTTP Mock Lib namespace

The tests call `new HttpMock()`. When HTTP Mock Lib is installed as its package (`http-mock-lib` `namespace` is `btcdev`), replace every `HttpMock` type reference with `btcdev.HttpMock`.

## Proof

Checked on 2026-12-17 in a scratch org at API 68.0, with HTTP Mock Lib v1.3.0 from source:

- Without the Nebula block: `RestClientTest` (7), `RestClientHttpMockTest` (3) and `RestClientCalloutMockTest` (3) pass, 13 of 13.
- With the block and Nebula Logger v4.19.5 (unlocked): the same 13 plus `RestClientLoggingTest` pass. That test failed before the response-header allowlist, because Nebula logged `Set-Cookie`.
- `RestClient` also compiles with its `-meta.xml` at API 45.0, 50.0 and 59.0.
- Prettier: clean. sfstack PMD rules: no Critical or Warning findings. The tests get Suggestions only: assertion messages and `System.runAs`, which don't apply to a client with no data access.
