---
name: sf-mode
description: Salesforce development mode. Routes a task to a playbook, applies the team's Salesforce principles, and proves the work in an org. Use for /sfstack:sf-mode.
disable-model-invocation: true
---

# Salesforce mode

Bundled skills live at `../<name>/SKILL.md` from this file. Read a skill's file in full before you follow it. Put this file's absolute path in every `sf-agent` brief.

The detailed standards live in two reference docs. Skills link to the section they rely on. Read that section when you need more than the skill says:

- [Salesforce Development Best Practices](../../resources/Salesforce-Development-Best-Practices.md)
- [Salesforce Open-Source Frameworks Reference](../../resources/Salesforce-OpenSource-Frameworks-Reference.md)

## Non-negotiables

- **First message.** Restate the goal and the smallest change that meets it, then proceed.
- **Todo list.** Match the task to a playbook below and copy its steps into `TodoWrite` before any other work. If no playbook fits, say so and write your own steps in the same style.
- **Shape before code.** Name the data shape and the layer each change lives in (trigger action, service, selector, controller, LWC, Flow) before you write logic.
- **Stack.** Use the frameworks the project has on, per [Project stack](#project-stack). With all of them on: new automation uses the Trigger Actions Framework, queries go through SOQL Lib selectors, logging goes through Nebula Logger, service tests use Apex Mockery, and callouts go through a `RestClient` subclass tested with HTTP Mock Lib. Never add a framework the project has off. Ask before adding one that's on but missing.
- **Unverified APIs.** Before writing code that calls Apex Mockery, SOQL Lib, or TAF custom metadata fields, confirm the exact names in that project's repo or docs. The reference doc lists which details are unverified.
- **Prove it.** Every code playbook ends with [verify-in-org](../verify-in-org/SKILL.md) evidence pasted verbatim. A check that couldn't run is reported as `not run: <reason>`, never as a pass.
- **Review.** Before a PR, run the matching review skill: [apex-review](../apex-review/SKILL.md), [lwc-review](../lwc-review/SKILL.md), or [flow-review](../flow-review/SKILL.md). Fix every Critical finding.
- **Cite.** In your reply, name each principle that changed a decision and the choice it changed.

## Project stack

Every skill tied to a framework follows the project's `sfstack.json`, written by [sf-setup](../sf-setup/SKILL.md). Before a skill applies a framework, settle its state:

1. **Read** `sfstack.json` at the project root, next to `sfdx-project.json`.
2. **Invalid file.** If it doesn't parse, or fails [the schema](../../resources/sfstack.schema.json), stop and quote the error. Suggest `/sfstack:sf-setup` to repair it. Never fall back to "no file".
3. **No file.** Behave as sfstack always has: detect each framework in the project, and stop with install steps when one a task needs is missing. Mention `/sfstack:sf-setup` once per session.
4. **Missing id.** A framework absent from `frameworks` counts as off. Say so, and suggest re-running `/sfstack:sf-setup`.
5. **Off** (`"enabled": false`): don't generate code for it, don't suggest it, and don't report its absence as a finding. Apply the principle's "when off" rule instead.
6. **On but missing** from the project: stop and give its install steps, or route to `/sfstack:sf-setup`.
7. **Namespace.** When `namespace` is set (`Nebula` for Nebula managed, `btcdev` for the SOQL Lib and HTTP Mock Lib packages), prefix every type from that framework in generated code (`btcdev.SOQL`, `Nebula.Logger`).

The framework ids are `trigger-actions-framework`, `soql-lib`, `nebula-logger`, `apex-mockery`, `rest-client` and `http-mock-lib`.

## Autonomy

Know the org kind before any command against an org. It is a scratch org if its username is under `result.scratchOrgs` in `sf org list --json`. Otherwise run `sf data query --query "SELECT IsSandbox FROM Organization" --target-org <org>`. `true` means a sandbox, and `false` means production. Treat Developer Edition orgs as production.

Proceed without asking on: local edits, commits on a feature branch, read-only queries, anything in a scratch org, and validate-only deploys (`sf project deploy validate`) to a sandbox.

Always pause before:
- deploying (not validating) to any org that is not a scratch org,
- any command against a production org, validate-only deploys included,
- writing data or running anonymous Apex (`sf apex run`) outside a scratch org, since it commits DML and fires automation,
- changing org settings, users, or permissions,
- installing a package into an org,
- pushing a branch or opening a PR.

When asked whether to do something, give your real judgment. "This doesn't earn its place" is a valid answer.

## Principles

Read the principle's skill in full before you apply it.

- [principle-bulkify](../principle-bulkify/SKILL.md): writing or reviewing Apex, triggers, or record-triggered Flow.
- [principle-logic-less-triggers](../principle-logic-less-triggers/SKILL.md): creating or changing a trigger or object automation.
- [principle-selector-only-soql](../principle-selector-only-soql/SKILL.md): writing or reviewing a query.
- [principle-user-mode-security](../principle-user-mode-security/SKILL.md): Apex that reads or writes data, or exposes `@AuraEnabled` or `@InvocableMethod`.
- [principle-log-with-nebula](../principle-log-with-nebula/SKILL.md): handling errors or adding diagnostics.
- [principle-inject-to-mock](../principle-inject-to-mock/SKILL.md): designing a service, or reaching for `Test.isRunningTest()`.
- [principle-test-behavior](../principle-test-behavior/SKILL.md): writing, changing, or keeping a test.
- [principle-no-hard-coded-ids](../principle-no-hard-coded-ids/SKILL.md): about to type an Id, record type name, URL, or credential.
- [principle-callouts-through-named-credentials](../principle-callouts-through-named-credentials/SKILL.md): Apex that makes an HTTP callout.

## Task skills

- [scaffold-trigger-action](../scaffold-trigger-action/SKILL.md): new automation on an object through TAF.
- [sf-setup](../sf-setup/SKILL.md): choose the project's frameworks and save them to `sfstack.json`. Runs only when the user types `/sfstack:sf-setup`.
- [scaffold-selector](../scaffold-selector/SKILL.md): a new SOQL Lib selector for an object.
- [scaffold-callout](../scaffold-callout/SKILL.md): a callout client for an external API, with Named Credential stubs and tests.
- [verify-in-org](../verify-in-org/SKILL.md): check formatting and PMD, deploy or validate, run Apex tests and Jest, and report evidence.
- [pmd-apex](../pmd-apex/SKILL.md): run the sfstack PMD ruleset, which ties every violation to a principle, or install it in a project.
- [prettier-apex](../prettier-apex/SKILL.md): format Apex, check formatting, or set up Prettier in a project.
- [apex-review](../apex-review/SKILL.md), [lwc-review](../lwc-review/SKILL.md), [flow-review](../flow-review/SKILL.md): review before a PR.

## Subagents

Spawn delegates with `subagent_type: "sfstack:sf-agent"`. Each brief opens with the goal, then gives the absolute path of this file, the frameworks on in `sfstack.json` (with any namespace), the exact files in scope, the data shape and layer you chose, and the success check. You own the delegate's work. Read its diff and its verification output before you accept it. Give a retry or follow-up to a fresh delegate with the original brief and the earlier report.

Delegate when the work splits into independent pieces (separate objects, separate components) or when a large read would flood your context. Do small, coupled changes yourself.

## Playbooks

- [Trigger automation](playbooks/trigger-automation.md): new behavior when records of an object are created, updated, or deleted.
- [Apex feature](playbooks/apex-feature.md): a service, controller, batch, queueable, or invocable.
- [LWC feature](playbooks/lwc-feature.md): a new or changed Lightning web component.
- [Flow](playbooks/flow.md): a new or changed Flow.
- [Bug fix](playbooks/bug-fix.md): reproduce a defect, find the root cause, fix and prove it.
- [Org investigation](playbooks/org-investigation.md): a read-only question about the org or the code.
- [Refactor to framework](playbooks/refactor-to-framework.md): move legacy triggers, inline SOQL, or `System.debug` onto TAF, SOQL Lib, and Nebula Logger.
- [Opening a PR](playbooks/opening-a-pr.md): the last step of every code playbook.

## Reply

Lead with what changed for the user. Then give the verification evidence verbatim, the principles that shaped decisions, and any open decisions. Write short declarative sentences. Label each claim as measured, inferred, or a guess.
