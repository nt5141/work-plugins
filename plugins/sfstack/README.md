# sfstack

A Salesforce development stack for Claude Code and Antigravity CLI. It routes Salesforce work through playbooks, holds the team's standards as short principle skills, scaffolds code on open-source frameworks you choose per project, and proves the work in an org before calling it done.

The shape follows [pstack](https://github.com/cursor/plugins/tree/main/pstack): one entry command, playbooks, one-rule principles, and a delegate agent. sfstack is standalone and doesn't need pstack.

## Stack

| Concern | Framework |
|---|---|
| Trigger orchestration | [Trigger Actions Framework](https://github.com/mitchspano/trigger-actions-framework) |
| Logging | [Nebula Logger](https://github.com/jongpie/NebulaLogger) |
| Queries and selectors | [SOQL Lib](https://github.com/beyond-the-cloud-dev/soql-lib) |
| Unit-test mocking | [Apex Mockery](https://github.com/salesforce/apex-mockery) |
| HTTP callouts | `RestClient` base class on Named Credentials, generated from [Apex Recipes](https://github.com/trailheadapps/apex-recipes) |
| Callout tests | [HTTP Mock Lib](https://github.com/beyond-the-cloud-dev/http-mock-lib) |

Each project picks which of these it uses with `/sfstack:sf-setup`, which saves the choice to `sfstack.json` at the project root. Every skill follows that file: it never generates code for a framework you turned off, and stops with install steps when one you turned on is missing. Without the file, the skills detect what's installed.

## Install

### Claude Code

```
/plugin marketplace add nt5141/work-plugins
/plugin install sfstack@work-plugins
```

### Antigravity CLI

```
agy plugin install ./plugins/sfstack
```

Requires the Salesforce CLI (`sf`). The following are used when present, and their checks report `not run` otherwise:

- Code Analyzer (`sf plugins install code-analyzer`) with Java 11+, for PMD.
- Node with `prettier` and `prettier-plugin-apex`, for formatting.
- LWC Jest (`@salesforce/sfdx-lwc-jest`).

## Quick start

In each Salesforce project, choose its stack once:

```
/sfstack:sf-setup
```

Then start any non-trivial Salesforce task with `/sfstack:sf-mode`:

```
/sfstack:sf-mode when an Opportunity moves to Closed Won, create a renewal Opportunity one year out.
/sfstack:sf-mode the account rollup is wrong after bulk loads of 200+ contacts. repro first, then fix.
/sfstack:sf-mode move AccountTriggerHandler onto the Trigger Actions Framework without changing behavior.
```

`sf-mode` restates the goal, picks a playbook, copies its steps into a todo list, and runs the other skills as the steps need them. It finishes with `verify-in-org` evidence and a PR body.

Each implementation plan, including each plan in a superpowers roadmap (`docs/superpowers/plans/*.md`), gets its own branch cut from the latest `origin/main` and reaches `main` only through its own pull request. `branch-per-plan` applies this, and it removes the local-merge option from superpowers' `finishing-a-development-branch`. For hard enforcement, turn on branch protection for `main` on GitHub.

## Playbooks

| Playbook | For |
|---|---|
| [Trigger automation](skills/sf-mode/playbooks/trigger-automation.md) | New behavior when records are created, updated, or deleted |
| [Apex feature](skills/sf-mode/playbooks/apex-feature.md) | Services, controllers, batch, queueable, invocable |
| [LWC feature](skills/sf-mode/playbooks/lwc-feature.md) | New or changed Lightning web components |
| [Flow](skills/sf-mode/playbooks/flow.md) | New or changed Flows |
| [Bug fix](skills/sf-mode/playbooks/bug-fix.md) | Reproduce with a failing test, find the root cause, fix and prove it |
| [Org investigation](skills/sf-mode/playbooks/org-investigation.md) | Read-only questions about the org or the code |
| [Refactor to framework](skills/sf-mode/playbooks/refactor-to-framework.md) | Move legacy triggers, inline SOQL, and `System.debug` onto the stack |
| [Opening a PR](skills/sf-mode/playbooks/opening-a-pr.md) | The last step of every code playbook |

## Skills

| Skill | Use it when |
|---|---|
| `/sfstack:sf-setup` | Choosing a project's frameworks, saving them to `sfstack.json`, and adding them to the project. Runs only when you type it. |
| `/sfstack:sf-mode` | Starting any non-trivial Salesforce task. Runs only when you type it. |
| `/sfstack:branch-per-plan` | Starting or finishing an implementation plan: one branch from the latest `main` per plan, and one PR into `main` |
| `/sfstack:scaffold-trigger-action` | Adding automation to an object through TAF |
| `/sfstack:scaffold-selector` | Adding or extending a SOQL Lib selector |
| `/sfstack:scaffold-callout` | Calling an external REST API: client class, Named Credential stubs, tests |
| `/sfstack:verify-in-org` | Proving a change: formatting, PMD, validate or deploy, Apex tests, Jest |
| `/sfstack:pmd-apex` | Running the sfstack PMD ruleset, which ties every violation to a principle, or installing it in a project |
| `/sfstack:prettier-apex` | Formatting Apex, checking formatting in CI, or setting up Prettier in a project |
| `/sfstack:apex-review` | Reviewing Apex, triggers, and tests |
| `/sfstack:lwc-review` | Reviewing Lightning web components |
| `/sfstack:flow-review` | Reviewing Flow metadata |

## Principles

| Principle | Rule |
|---|---|
| `principle-bulkify` | Every path handles 200 records. No SOQL, DML, or subflow in loops. |
| `principle-logic-less-triggers` | One trigger per object that only calls the TAF handler. |
| `principle-selector-only-soql` | Queries live in a `SOQL_<Object>` selector. |
| `principle-user-mode-security` | Declare sharing. Enforce CRUD and FLS in user mode. Validate client input. |
| `principle-log-with-nebula` | Log through Nebula Logger and save once per entry point. |
| `principle-inject-to-mock` | Pass collaborators in so tests can stub them. |
| `principle-test-behavior` | Assert observable behavior, with bulk, negative, and permission cases. |
| `principle-no-hard-coded-ids` | Read Ids and settings from metadata, not literals. |
| `principle-callouts-through-named-credentials` | Callouts go through a client on a Named Credential, with a timeout, never after DML, async from triggers. |

Every principle has rules in the [sfstack PMD ruleset](resources/pmd/sfstack-apex-ruleset.xml): 27 rules in all, including two custom XPath rules for inject-to-mock and selector-only SOQL. Each violation's message names its principle. `npm run validate` checks that every rule names a principle that exists.

## Agent

`sfstack:sf-agent` is the delegate `sf-mode` spawns for independent pieces of work. It reads `sf-mode` before doing anything.

## Autonomy

sfstack proceeds on its own with local edits, cutting a plan's branch from `origin/main`, commits on that branch, read-only queries, anything in a scratch org, and validate-only deploys to sandboxes. It always asks before deploying to a sandbox or production org, running any command against production (validate-only included, with Developer Edition treated as production), writing data or running anonymous Apex outside a scratch org, changing org settings, installing packages, or pushing a branch. It never commits on `main`, merges into `main` locally, or merges a PR, unless you say so in your own words.

## Reference docs

The detailed standards live in [`resources/`](resources). Skills link to the section they rely on, so a change there reaches every skill that cites it.

- [Salesforce Development Best Practices](resources/Salesforce-Development-Best-Practices.md)
- [Salesforce Open-Source Frameworks Reference](resources/Salesforce-OpenSource-Frameworks-Reference.md)

Templates that skills install into a project:

- [`resources/pmd/`](resources/pmd): `sfstack-apex-ruleset.xml` and `code-analyzer.yml`
- [`resources/prettier/`](resources/prettier): `.prettierrc` and `.prettierignore`, matching `sf project generate`
- [`resources/callout/`](resources/callout/README.md): `RestClient` and its tests, for `scaffold-callout`
- [`resources/sfstack.schema.json`](resources/sfstack.schema.json): the format `sf-setup` writes

Re-check the frameworks reference at every release, or at least every six months. Package version Ids are deliberately absent, so read them from each project's README at install time.

## Structure

```
.antigravity-plugin/plugin.json
.claude-plugin/plugin.json
agents/sf-agent.md
resources/                       reference docs (source of truth)
  sfstack.schema.json            format of a project's sfstack.json
  callout/                       RestClient templates and tests
  pmd/                           PMD ruleset + Code Analyzer config
  prettier/                      Prettier config templates
skills/
  sf-setup/SKILL.md              per-project framework choice
  sf-mode/SKILL.md               entry point
  sf-mode/playbooks/*.md
  branch-per-plan/SKILL.md       one branch and one PR per plan
  principle-*/SKILL.md           one rule each
  apex-review/  lwc-review/  flow-review/
  scaffold-trigger-action/  scaffold-selector/  scaffold-callout/
  pmd-apex/  prettier-apex/
  verify-in-org/
```

## Development

From the repository root:

```
npm test            # validator unit tests
npm run validate    # check manifests, skill frontmatter, links, anchors, the sf-mode index, PMD rule principle tags, and sfstack.json framework ids
claude plugin validate plugins/sfstack
agy plugin validate --strict plugins/sfstack
```
