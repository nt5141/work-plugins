# sfstack sf-setup and HTTP Callouts Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add `/sfstack:sf-setup`, which saves a project's framework choices to `sfstack.json`, make every framework-tied skill follow that file, and add an HTTP callout stack: a generated `RestClient`, HTTP Mock Lib tests, Nebula HTTP logging, a `scaffold-callout` skill and a callout principle.

**Architecture:** `resources/sfstack.schema.json` defines the six framework ids. `sf-setup` writes `sfstack.json` in the user's project, and each framework-tied skill reads it in its first step. Apex templates live in `resources/callout/` as real files, so they can be formatted, linted and deployed for proof. `scaffold-callout` copies them into the project. The validator ties the schema's ids to the `sf-setup` skill.

**Tech Stack:** Markdown skills, JSON Schema (draft 2020-12), Apex (API version read from the project), Node test runner for the validator, Salesforce CLI for proof.

**Spec:** `docs/superpowers/specs/2026-12-17-sfstack-sf-setup-callouts-design.md`

## Global Constraints

- Framework ids, exactly: `trigger-actions-framework`, `soql-lib`, `nebula-logger`, `apex-mockery`, `rest-client`, `http-mock-lib`.
- `install` values: `package`, `source`, `generated` (rest-client only), `existing`.
- Recorded namespaces: Nebula Logger managed package `Nebula`, HTTP Mock Lib package `btcdev`. Empty string means none.
- Config file: `sfstack.json` at the Salesforce project root, next to `sfdx-project.json`.
- No file means today's behavior, plus one mention of `/sfstack:sf-setup`. A framework missing from the file counts as not chosen.
- Source installs go to `libs/<framework-id>/`, registered in `sfdx-project.json` `packageDirectories`, keeping each library's license and copyright notice.
- No `04t…` Ids anywhere in the plugin. Version Ids are read from the repo's README or latest release at install time.
- Never install into an org, overwrite `sfstack.json`, or edit `sfdx-project.json` without asking (sf-mode Autonomy).
- `sf-setup` has `disable-model-invocation: true`.
- RestClient: default timeout 10000 ms, max 120000 ms. Native `PATCH`. No forced trailing slash. Each query key and value is URL-encoded. `virtual with sharing`. Never log `Authorization`, `Proxy-Authorization`, `Cookie`, `X-API-Key` (case-insensitive) or headers the caller marks sensitive.
- New principle folder: `skills/principle-callouts-through-named-credentials/`.
- `plugin.json` version `0.4.0`, with added keywords `http`, `callout`, `named-credentials`.
- Every task ends with `npm test` and `npm run validate` passing.

## Review Focus

1. **A namespaced target org.** No-namespace unlocked packages (TAF, Nebula unlocked, Apex Mockery) can't install there. `sf-setup` must default those to `source` and say why. Task 4 adds this as a walkthrough case.
2. **A `sfstack.json` that is invalid JSON or has an unknown `install` value.** Skills must stop and quote the problem, not fall back to "no file". Task 6 adds this to the shared config step, and Task 4 to sf-setup's detect step.
3. **HTTP Mock Lib installed as a package.** Generated tests must say `btcdev.HttpMock`, or they won't compile. Task 5 covers this in scaffold-callout's rules and walkthrough.
4. **Query values with `&`, `=`, spaces, non-ASCII or null.** These are the original RestClient's bug. Task 3 pins them with `buildQuery` tests.
5. **A secret in headers reaching a log.** Task 3 pins case-insensitive redaction with a `redactHeaders` test.

---

### Task 1: Validator ties schema framework ids to sf-setup

**Files:** Modify `scripts/validate-plugin.mjs`, `scripts/validate-plugin.test.mjs`.

**Interfaces:**
- Produces: `checkPlugin` additionally checks `resources/sfstack.schema.json` when present. It reads the keys of `properties.frameworks.properties`. Each key must appear as `` `<id>` `` in `skills/sf-setup/SKILL.md`. If the schema doesn't parse, that's one error naming the file. If the schema exists but `skills/sf-setup/SKILL.md` doesn't, that's one error.

- [ ] **Step 1: Write the failing tests** in `scripts/validate-plugin.test.mjs`, using `makePlugin` and `skill`:

```js
const schema = (ids) => JSON.stringify({ properties: { frameworks: { properties: Object.fromEntries(ids.map((i) => [i, {}])) } } });

test('reports framework id missing from sf-setup', () => {
  const dir = makePlugin({
    'resources/sfstack.schema.json': schema(['soql-lib', 'rest-client']),
    'skills/sf-setup/SKILL.md': skill('sf-setup', 'Uses `soql-lib`.'),
  });
  const errors = checkPlugin(dir);
  assert.equal(errors.length, 1);
  assert.match(errors[0], /rest-client/);
});

test('reports unparseable schema', () => {
  const dir = makePlugin({ 'resources/sfstack.schema.json': '{', 'skills/sf-setup/SKILL.md': skill('sf-setup') });
  const errors = checkPlugin(dir);
  assert.equal(errors.length, 1);
  assert.match(errors[0], /sfstack\.schema\.json/);
});

test('accepts schema ids named in sf-setup', () => {
  const dir = makePlugin({
    'resources/sfstack.schema.json': schema(['soql-lib']),
    'skills/sf-setup/SKILL.md': skill('sf-setup', 'Uses `soql-lib`.'),
  });
  assert.deepEqual(checkPlugin(dir), []);
});
```

- [ ] **Step 2: Run `npm test`.** Expected: the 3 new tests fail.
- [ ] **Step 3: Implement `checkFrameworkIds(root, errors)` in `scripts/validate-plugin.mjs`** and call it from `checkPlugin`. Match the id in the raw skill text, not after `stripCode`, because the ids sit in backticks.
- [ ] **Step 4: Run `npm test`.** Expected: all pass (14). Then run `npm run validate`. Expected: `ok` (no schema yet).
- [ ] **Step 5: Commit** `test: validate sfstack.json framework ids against sf-setup`.

### Task 2: Frameworks reference gains HTTP callouts

**Files:** Modify `plugins/sfstack/resources/Salesforce-OpenSource-Frameworks-Reference.md`.

**Interfaces:**
- Produces anchors used by later tasks:
  - `#6-http-callouts`
  - `#7-how-they-fit-together` (renumbered from 6)
  - `#8-plugin-guidance` (from 7)
  - `#9-verification-notes-and-gaps` (from 8)

- [ ] **Step 1: Add section `## 6. HTTP callouts`** before the current section 6. It has subsections:
  - **RestClient pattern.** Apex Recipes, CC0-1.0, https://github.com/trailheadapps/apex-recipes, with the four fixes from the spec and why.
  - **HTTP Mock Lib.** Repo, docs https://httpmock.beyondthecloud.dev, MIT with copyright notice, package namespace `btcdev` or source with no namespace. API taken from its README: `whenGetOn` … `whenHeadOn`, `body`, `contentType*`, `statusCode*`, `header`, `mock()`.
  - **Nebula HTTP logging.** `setHttpRequestDetails` / `setHttpResponseDetails`.
  - **External Services** for APIs with an OpenAPI spec.
  - **Considered and not adopted.** HTTPCalloutFramework (2021), ffhttp-core (2020), ApexCallouts (2020).
- [ ] **Step 2: Renumber the later sections, and update the Contents list and the in-file anchors.** Add an HTTP row to the quick selection guide and to the "how they fit together" diagram. Add HTTP Mock Lib and the RestClient facts to the verification notes, dated 2026-12-17. Rename "How the four fit together" to "How they fit together".
- [ ] **Step 3: Fix inbound links.** Run `npm run validate`. Expected: it lists every broken `#7-plugin-guidance` or `#8-…` anchor in other skills. Update each one. Re-run. Expected: `ok`.
- [ ] **Step 4: Commit** `docs(sfstack): add HTTP callouts to frameworks reference`.

### Task 3: RestClient templates and proof

**Files:** Create in `plugins/sfstack/resources/callout/`:
- `RestClient.cls`, `RestClient.cls-meta.xml`
- `RestClientTest.cls`, `RestClientTest.cls-meta.xml` (HTTP Mock Lib variant)
- `RestClientCalloutMockTest.cls`, `RestClientCalloutMockTest.cls-meta.xml` (plain `HttpCalloutMock` variant, used when HTTP Mock Lib is off)
- `README.md` (what each file is, the marker convention, the CC0 attribution)

**Interfaces:**
- Produces (`RestClient.cls`):
  - `public virtual with sharing class RestClient`
  - `public enum HttpVerb { GET, POST, PUT, PATCH, DEL, HEAD }`
  - `public class CalloutException extends Exception { public Integer statusCode; public String responseBody; }`
  - `@TestVisible protected Integer timeoutMs = 10000`, applied with `setTimeout` in `buildRequest`. Tests read this field, since `HttpRequest` may not expose a timeout getter.
  - Inside the class, the inner `CalloutException` shadows the platform one. Catch the platform exception as `System.CalloutException`.
  - `public RestClient(String namedCredentialName)`
  - `protected RestClient()`
  - `public RestClient withTimeout(Integer milliseconds)` throws `IllegalArgumentException` outside 1..120000.
  - `public RestClient throwOnErrorStatus()` makes non-2xx responses throw `CalloutException`.
  - `@TestVisible protected HttpRequest buildRequest(HttpVerb method, String path, Map<String, String> queryParams, String body, Map<String, String> headers)`
  - `protected HttpResponse send(HttpVerb method, String path, Map<String, String> queryParams, String body, Map<String, String> headers)`
  - Shorthands, each calling `send` with default headers `Content-Type: application/json`, `Accept: application/json`:
    - `protected HttpResponse get(String path, Map<String, String> queryParams)`
    - `post(String path, String body)`
    - `put(String path, String body)`
    - `patch(String path, String body)`
    - `del(String path)`
  - `@TestVisible static String buildQuery(Map<String, String> params)`: empty or null gives `''`. Null values are skipped. Otherwise `?k=v&k2=v2`, each part encoded with `EncodingUtil.urlEncode(…, 'UTF-8')`.
  - `@TestVisible static Map<String, String> redactHeaders(Map<String, String> headers, Set<String> extraSensitive)`: drops the sensitive keys case-insensitively.
  - Endpoint: `'callout:' + namedCredentialName + path + buildQuery(queryParams)`. `path` must start with `/`, otherwise `IllegalArgumentException`.
  - Nebula block: inside `send`, on a non-2xx response or a caught `System.CalloutException`, call `Logger.error(...)` with `setHttpRequestDetails` (a request rebuilt from `redactHeaders`) and `setHttpResponseDetails`. Wrap it in the line markers `// sfstack:nebula:begin` and `// sfstack:nebula:end`. scaffold-callout deletes the block when Nebula is off, and deletes only the marker lines when it's on. No `Logger.saveLog()` in the client.
  - Header comment: "Adapted from trailheadapps/apex-recipes RestClient (CC0-1.0)."

- [ ] **Step 1: Write the failing tests.** `RestClientTest.cls` is `@IsTest private` and uses a `RestClient` subclass inside the test to reach protected methods. Tests and assertions:
  - `buildQuery_encodesKeysAndValues`: `{'q' => 'a&b=c d', 'name' => 'Zoë'}` contains `q=a%26b%3Dc+d` and `name=Zo%C3%AB`, starts with `?`, and has exactly one `&` between the pairs.
  - `buildQuery_skipsNullsAndHandlesEmpty`: `{'a' => null}` gives `''`. `null` gives `''`. `new Map<String, String>()` gives `''`.
  - `buildRequest_setsEndpointMethodBody`: PATCH `/items/1` with body `{"x":1}` gives endpoint `callout:Test_NC/items/1`, method `PATCH`, that body, and header `Content-Type` = `application/json`.
  - `withTimeout_setsTimeout`: a new client has `timeoutMs == 10000`. After `withTimeout(5000)`, `timeoutMs == 5000`.
  - `buildRequest_rejectsPathWithoutLeadingSlash`: `items` throws `IllegalArgumentException`.
  - `withTimeout_rejectsOutOfRange`: `0` and `120001` throw `IllegalArgumentException`.
  - `redactHeaders_dropsSensitiveCaseInsensitive`: `{'AUTHORIZATION','x-api-key','Cookie','X-Trace','Accept'}` plus extra `{'x-trace'}` leaves only `Accept`.
  - `send_returnsResponseOn500ByDefault`: `new HttpMock().whenGetOn('/items').statusCodeInternalServerError().mock()`, then `get('/items', null).getStatusCode()` is `500`.
  - `send_throwsOn500WhenAsked`: same mock with `throwOnErrorStatus()` throws `RestClient.CalloutException` with `statusCode == 500`.
  - `send_returnsBodyOn200`: `whenGetOn('/items').body('{"ok":true}').statusCodeOk()` returns that body.

  `RestClientCalloutMockTest.cls` repeats the last three with an inner `HttpCalloutMock` class instead of `HttpMock`.
- [ ] **Step 2: Prove they fail.** In a scratch project (`sf project generate` in the scratchpad), copy the test classes plus HTTP Mock Lib's source classes from its latest release. Deploy to a scratch org, if one is available, and run the tests. Expected: compile failure, `RestClient` missing. With no scratch org, record `not run: no scratch org` and go on.
- [ ] **Step 3: Implement `RestClient.cls`** to the interface above.
- [ ] **Step 4: Run in the scratch org.** Expected: all tests in both classes pass, with the Nebula block stripped. With Nebula Logger installed in the org, also run with the block kept. Otherwise record `not run: Nebula not in org`. Run `npx prettier --check` and `sf code-analyzer run -r "pmd:sfstack-apex"` on the three classes (pmd-apex skill). Expected: formatted, and no Critical findings.
- [ ] **Step 5: Commit** `feat(sfstack): add RestClient callout templates`.

### Task 4: sfstack.json schema and the sf-setup skill

**Files:**
- Create: `plugins/sfstack/resources/sfstack.schema.json`
- Create: `plugins/sfstack/skills/sf-setup/SKILL.md`
- Modify: `plugins/sfstack/skills/sf-mode/SKILL.md`, to list sf-setup under Task skills.

**Interfaces:**
- Produces the schema, draft 2020-12:
  - Object with required `version` (const `1`) and `frameworks`, and an optional `$schema` string. No other top-level keys.
  - `frameworks.properties` has exactly the six ids, `additionalProperties: false`. Each is `{ enabled: boolean (required), install: enum [package, source, generated, existing], namespace: string, className: string }`.
  - `generated` is allowed only for `rest-client` (`if`/`then` or a per-id enum).
- Produces the skill: frontmatter `name: sf-setup`, `disable-model-invocation: true`, and a description that starts "Choose which frameworks a Salesforce project uses…". Sections follow the spec's sf-setup steps 1-8. Detect rules per framework are listed verbatim from the spec, and the skill names each id in backticks.

- [ ] **Step 1: Write the schema.** Run `npm run validate`. Expected: 6 errors, one per id missing from `skills/sf-setup/SKILL.md`. This is Task 1's check failing.
- [ ] **Step 2: Write `sf-setup/SKILL.md`.** It must include:
  - **Invalid file.** An existing `sfstack.json` that doesn't parse or fails the schema makes the skill quote the error and ask whether to rebuild it from detection.
  - **Namespaced org.** `sfdx-project.json` `namespace` non-empty, or the org has a namespace prefix (`SELECT NamespacePrefix FROM Organization`), defaults no-namespace unlocked packages to `source`, with that reason.
  - **Preselection.** Nothing detected and no file means all six are pre-marked.
  - **Turning a framework off** leaves its code and lists what remains.
  - **Version Ids** are read from the repo's README or latest release, never written from memory.
  - **The question.** One `AskUserQuestion` with `multiSelect: true` covering all six, each option description one line.
- [ ] **Step 3: Run `npm run validate`.** Expected: `ok`.
- [ ] **Step 4: Walk through it.** In the scratch project from Task 3, follow the skill by hand in three cases:
  1. Empty project, no org: writes a file with all six on.
  2. A project with `SOQL.cls` and an existing file with `"install": "bogus"`: stops and quotes the schema error.
  3. `sfdx-project.json` with `"namespace": "acme"`: package-capable frameworks default to `source`.

  Validate each written `sfstack.json` against the schema with `npx --yes ajv-cli validate -s <schema> -d <file> --spec=draft2020`. Expected: case 1 valid, case 2 reported, case 3 valid with `source` installs.
- [ ] **Step 5: Commit** `feat(sfstack): add sf-setup skill and sfstack.json schema`.

### Task 5: Callout principle and scaffold-callout

**Files:**
- Create: `plugins/sfstack/skills/principle-callouts-through-named-credentials/SKILL.md`
- Create: `plugins/sfstack/skills/scaffold-callout/SKILL.md`
- Modify:
  - `plugins/sfstack/skills/sf-mode/SKILL.md`: list both.
  - `plugins/sfstack/resources/pmd/sfstack-apex-ruleset.xml`: retag `ApexSuggestUsingNamedCred` to `(sfstack: principle-callouts-through-named-credentials)`.
  - `plugins/sfstack/skills/principle-no-hard-coded-ids/SKILL.md`: the endpoints line links to the new principle.
  - `plugins/sfstack/skills/apex-review/SKILL.md`: adds a **Callouts** checklist section citing the principle, and its framework-detection step names RestClient and HTTP Mock Lib.
  - `plugins/sfstack/skills/sf-mode/playbooks/apex-feature.md`: a step "Integrations: use scaffold-callout".

**Interfaces:**
- Consumes:
  - Task 3's `RestClient` members and the marker convention.
  - Task 2's `#6-http-callouts` anchor.
  - Task 4's `sfstack.json` fields `enabled`, `install`, `namespace` for `rest-client`, `http-mock-lib`, `nebula-logger` and `apex-mockery`.
- Produces: the principle's checks, word for word from the spec's principle list, in the same shape as the other principle skills (one-paragraph rule, **Check** list, **Reference** line).

- [ ] **Step 1: Write the principle skill.** Retag the PMD rule, update `principle-no-hard-coded-ids`, and list the principle in sf-mode. Run `npm run validate`. Expected: `ok`.
- [ ] **Step 2: Write `scaffold-callout/SKILL.md`.**
  - **Prechecks:**
    - read `sfstack.json`, and stop if `rest-client` is off;
    - `sourceApiVersion`;
    - an existing `RestClient.cls`, which means reuse it and don't overwrite;
    - an existing `<Api>Client`, which means extend it.
  - **Generate:** copy `resources/callout/RestClient*.cls` and apply the Nebula marker rule. Pick the test variant by `http-mock-lib`. Prefix `HttpMock` with `btcdev.` when `http-mock-lib.namespace` is `btcdev`.
  - **`<Api>Client extends RestClient`:** one method per operation, typed inner request and response classes, no business logic.
  - **Named Credential and External Credential stubs** with placeholders and the permission-set note.
  - **Tests:** success, 4xx and 5xx per operation, plus an Apex Mockery service-test sample when `apex-mockery` is on.
  - **Trigger-path refusal:** point to a Queueable with `Database.AllowsCallouts` and a Finalizer.
  - **Finish:** prettier-apex, then verify-in-org.
- [ ] **Step 3: Update `apex-review` and the playbook.** Run `npm run validate`. Expected: `ok`.
- [ ] **Step 4: Walk through it.** In the scratch project, run scaffold-callout by hand for API `Weather`, Named Credential `Weather_API`, one operation `GET /forecast?city=`. Do it twice: with `http-mock-lib` source-installed, and with it as a package (`namespace: "btcdev"`). Deploy the source variant to the scratch org and run the tests. Expected: they pass. For the package variant, check that the generated test text uses `btcdev.HttpMock`. Without an org, record `not run: no scratch org` for the deploy.
- [ ] **Step 5: Commit** `feat(sfstack): add callout principle and scaffold-callout`.

### Task 6: Framework-tied skills follow sfstack.json

**Files:** Modify, in `plugins/sfstack/skills/`:
- `sf-mode/SKILL.md`
- `../agents/sf-agent.md`
- `scaffold-trigger-action/SKILL.md`
- `scaffold-selector/SKILL.md`
- `principle-logic-less-triggers/SKILL.md`
- `principle-selector-only-soql/SKILL.md`
- `principle-log-with-nebula/SKILL.md`
- `principle-inject-to-mock/SKILL.md`
- `principle-test-behavior/SKILL.md`
- `apex-review/SKILL.md`
- `verify-in-org/SKILL.md`
- `sf-mode/playbooks/*.md` (where a step names a framework)
- `pmd-apex/SKILL.md` (its install step drops `SoqlOutsideSelector` / `AvoidDebugStatements` when the file has `soql-lib` / `nebula-logger` off, in addition to today's detection)

**Interfaces:**
- Consumes: Task 4's schema fields.
- Produces: one shared rule, written once in sf-mode under a new `## Project stack` section and linked from the others as `../sf-mode/SKILL.md#project-stack`. The rule:
  - read `sfstack.json`;
  - invalid JSON or schema means stop and quote it;
  - no file means today's behavior plus one sf-setup mention;
  - a missing id counts as off and suggests re-running sf-setup;
  - on but not installed means stop with install steps.

- [ ] **Step 1: Write `## Project stack` in sf-mode** and rewrite its **Stack** non-negotiable to defer to it. sf-agent briefs carry the enabled list.
- [ ] **Step 2: Apply the spec's "when off" table** to each listed file. Scaffolders get a precheck that stops. Principles get a short **When <framework> is off** paragraph with the neutral rule from the table. `apex-review` applies a framework's checks only when it's on, and doesn't report an off framework as missing. `verify-in-org` builds its dependency list from the file.
- [ ] **Step 3: Run `npm run validate`.** Expected: `ok`, with every `#project-stack` link resolving.
- [ ] **Step 4: Spot-check by reading.** For each of the six ids, `Grep` the skills for its framework name and confirm every hit is either in an "on" path or covered by the shared rule. List any hit that isn't, and fix it.
- [ ] **Step 5: Commit** `feat(sfstack): make framework skills follow sfstack.json`.

### Task 7: README, manifests, final checks

**Files:** Modify:
- `plugins/sfstack/README.md`
- `plugins/sfstack/.claude-plugin/plugin.json`
- `.claude-plugin/marketplace.json`
- `README.md` (repo root, the sfstack row)

- [ ] **Step 1: Update the plugin README.**
  - **Stack table:** six rows, plus a line that `/sfstack:sf-setup` picks them per project.
  - **Quick start:** opens with `/sfstack:sf-setup`.
  - **Skills table:** adds `sf-setup` and `scaffold-callout`.
  - **Principles table:** adds the callout principle.
  - **Structure:** adds `resources/callout/` and `resources/sfstack.schema.json`.
  - **PMD rule count:** unchanged at 27 (a retag doesn't add rules).
- [ ] **Step 2: Bump `plugin.json`** to `0.4.0`, add the keywords, and update both descriptions to mention HTTP callouts and selectable frameworks.
- [ ] **Step 3: Run `npm test`, `npm run validate` and `claude plugin validate plugins/sfstack`.** Expected: all pass.
- [ ] **Step 4: Commit** `docs(sfstack): document sf-setup and callouts, bump to 0.4.0`.
