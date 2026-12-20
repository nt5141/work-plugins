---
name: sf-setup
description: Choose which frameworks a Salesforce project uses, save the choice to sfstack.json, and add the chosen frameworks to the project. Use for /sfstack:sf-setup, once per project and again whenever the stack changes.
disable-model-invocation: true
---

# Set up the project stack

sfstack supports six frameworks. Each project picks the ones it uses, and every other sfstack skill follows that choice ([Project stack](../sf-mode/SKILL.md#project-stack)). The choice lives in `sfstack.json` at the project root, next to `sfdx-project.json`, and is committed with the project. Its format is [sfstack.schema.json](../../resources/sfstack.schema.json).

| Id | Framework | For |
|---|---|---|
| `trigger-actions-framework` | [Trigger Actions Framework](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#2-trigger-actions-framework) | Triggers and record-triggered Flows, ordered through custom metadata |
| `soql-lib` | [SOQL Lib](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#4-soql-lib) | Queries in `SOQL_<Object>` selectors |
| `nebula-logger` | [Nebula Logger](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#3-nebula-logger) | Logging from Apex, LWC and Flow |
| `apex-mockery` | [Apex Mockery](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#5-apex-mockery) | Mocks for service unit tests |
| `rest-client` | [RestClient](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#6-http-callouts) | HTTP callouts through Named Credentials |
| `http-mock-lib` | [HTTP Mock Lib](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#6-http-callouts) | Fake HTTP responses in tests |

Nothing here installs into an org, edits `sfdx-project.json`, or writes `sfstack.json` without the user's yes.

## 1. Precheck

`sfdx-project.json` must exist in the current directory. If it doesn't, stop: this skill runs at a Salesforce project root.

## 2. Detect

Record, for each framework, whether it's present and how. Search the package directories listed in `sfdx-project.json`, and the `packageAliases` in it.

| Id | Present when | Install form |
|---|---|---|
| `trigger-actions-framework` | `MetadataTriggerHandler.cls` in source, or a TAF alias | alias means `package`, source means `source` (or `existing` outside `libs/`) |
| `soql-lib` | `SOQL.cls` in source, or a SOQL Lib alias | an alias means `package` with namespace `btcdev` |
| `nebula-logger` | `Logger.cls` in source, or a Nebula alias | an alias for the managed package means `package` with namespace `Nebula` |
| `apex-mockery` | the Apex Mockery classes in source (confirm the names against https://github.com/salesforce/apex-mockery), or an alias | same |
| `rest-client` | `RestClient.cls`, or another class that builds `callout:` endpoints and that API clients extend | `generated` if it carries the sfstack attribution comment, else `existing`. Record its class name. |
| `http-mock-lib` | `HttpMock.cls` in source, or an HTTP Mock Lib alias | an alias means `package` with namespace `btcdev` |

Also:

- **The org.** When a target org is set (`sf config get target-org --json`), run `sf package installed list --target-org <org> --json` and `sf data query --query "SELECT NamespacePrefix FROM Organization" --target-org <org> --json`. Both are read-only.
- **Namespace.** The project is namespaced when `sfdx-project.json` has a non-empty `namespace` or the org has a `NamespacePrefix`.
- **An existing `sfstack.json`.** Parse it and check it against the schema. If it doesn't parse, or fails the schema (an unknown id, an unknown `install` value, a missing `enabled`), quote the error and ask whether to rebuild the file from detection. Don't silently replace it.

## 3. Ask

Ask one multi-select question (`AskUserQuestion` with `multiSelect: true` in Claude Code, or `ask_question` with `is_multi_select: true` in Antigravity) with one option per framework. Each option description is one line: what it's for, and `detected` or `chosen before` when that applies.

Pre-mark the frameworks that are detected or enabled in the existing file. When nothing is detected and there's no file, pre-mark all six, since that is the recommended stack.

Then, for each newly chosen framework that isn't already present, ask how to install it:

| Id | Options | Default |
|---|---|---|
| `trigger-actions-framework` | `package` (unlocked) or `source` | `package` |
| `soql-lib` | `package` (namespace `btcdev`) or `source` (no namespace) | `source` |
| `nebula-logger` | `package` unlocked (no namespace) or managed (namespace `Nebula`) | unlocked |
| `apex-mockery` | `package` (unlocked, no namespace) or `source` | `package` |
| `rest-client` | `generated` (always) | |
| `http-mock-lib` | `package` (namespace `btcdev`) or `source` (no namespace) | `source` |

**Namespaced project:** an unlocked package without a namespace can't install into an org with a namespace. Default `trigger-actions-framework` and `apex-mockery` to `source` instead, and say why. Default `nebula-logger` to the managed package (namespace `Nebula`), which installs there. The other namespaced packages (SOQL Lib, HTTP Mock Lib) still work.

Before offering a package, check the library still publishes one: read its README or latest release.

## 4. Write sfstack.json

Show the file, then ask before writing it, or before overwriting an existing one:

```json
{
  "$schema": "<path to the plugin's resources/sfstack.schema.json>",
  "version": 1,
  "frameworks": {
    "trigger-actions-framework": { "enabled": true, "install": "package" },
    "soql-lib": { "enabled": true, "install": "source", "namespace": "" },
    "nebula-logger": { "enabled": true, "install": "package", "namespace": "" },
    "apex-mockery": { "enabled": true, "install": "package" },
    "rest-client": { "enabled": true, "install": "generated", "className": "RestClient" },
    "http-mock-lib": { "enabled": true, "install": "source", "namespace": "" }
  }
}
```

Write all six ids, with `"enabled": false` for the ones not chosen. Omit `$schema` if the plugin path isn't stable on this machine.

**Turning a framework off** only changes this file. Its classes, aliases and metadata stay. List what's left behind, so the user can remove it by hand if they want to.

## 5. Add to the project

For each framework that is now on but not present, show the change and ask before making it:

- **Package.** Add an alias to `sfdx-project.json` `packageAliases`. Read the package version Id (`04t…`) from the library's README or latest release at this moment. Never write one from memory.
- **Source.** From the library's latest release tag, copy the directory listed below into `libs/<framework-id>/`, keeping its folder structure. Add `{ "path": "libs/<framework-id>" }` to `packageDirectories`. Leave out tests, recipes and sample apps, but keep every other metadata type in that directory: TAF needs its custom metadata types and Nebula Logger its objects, platform events and components, not just classes. Keep each library's `LICENSE` file in `libs/<framework-id>/`, and keep the copyright notices in the classes.
  - `trigger-actions-framework`: the `trigger-actions-framework/` directory.
  - `nebula-logger`: `nebula-logger/core/` only (the plugins are optional and separate).
  - `soql-lib`: the `package/` directory.
  - `apex-mockery`: `force-app/src/`.
  - `http-mock-lib`: `force-app/main/default/classes/HttpMock.cls` and its `-meta.xml` (the no-namespace copy).
  - Confirm each path in the library's `sfdx-project.json` at that tag before copying, since repos move.
- **`rest-client`.** Generate the base class and its test with the `scaffold-callout` rules ([scaffold-callout](../scaffold-callout/SKILL.md), step 2).

## 6. Install into an org

Only with the user's yes, per [sf-mode Autonomy](../sf-mode/SKILL.md#autonomy), and only for `package` installs:

```bash
sf package install --package <04t…> --target-org <org> --wait 20 --security-type AdminsOnly
```

Install in dependency order. Deploy source installs with the normal deploy, or leave them for [verify-in-org](../verify-in-org/SKILL.md).

## 7. Offer tooling

If the project has no Prettier config or no sfstack PMD ruleset, offer once to run the setup step of [prettier-apex](../prettier-apex/SKILL.md) and the install step of [pmd-apex](../pmd-apex/SKILL.md).

## 8. Report

List what was chosen, written, installed and skipped, with `not run: <reason>` for anything the user declined or that couldn't run. Name the frameworks turned off whose code is still in the project.
