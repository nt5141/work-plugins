# sfstack

A Salesforce development stack for Claude Code. It routes Salesforce work through playbooks, holds the team's standards as short principle skills, scaffolds code on a fixed set of open-source frameworks, and proves the work in an org before calling it done.

The shape follows [pstack](https://github.com/cursor/plugins/tree/main/pstack): one entry command, playbooks, one-rule principles, and a delegate agent. sfstack is standalone and doesn't need pstack.

## Stack

| Concern | Framework |
|---|---|
| Trigger orchestration | [Trigger Actions Framework](https://github.com/mitchspano/trigger-actions-framework) |
| Logging | [Nebula Logger](https://github.com/jongpie/NebulaLogger) |
| Queries and selectors | [SOQL Lib](https://github.com/beyond-the-cloud-dev/soql-lib) |
| Unit-test mocking | [Apex Mockery](https://github.com/salesforce/apex-mockery) |

The skills check that each framework is installed in your project and stop with install steps if it isn't.

## Install

```
/plugin marketplace add nt5141/work-plugins
/plugin install sfstack@work-plugins
```

Requires the Salesforce CLI (`sf`). Code Analyzer (`sf plugins install code-analyzer`) and LWC Jest (`@salesforce/sfdx-lwc-jest`) are used when present.

## Quick start

Start any non-trivial Salesforce task with `/sfstack:sf-mode`:

```
/sfstack:sf-mode when an Opportunity moves to Closed Won, create a renewal Opportunity one year out.
/sfstack:sf-mode the account rollup is wrong after bulk loads of 200+ contacts. repro first, then fix.
/sfstack:sf-mode move AccountTriggerHandler onto the Trigger Actions Framework without changing behavior.
```

`sf-mode` restates the goal, picks a playbook, copies its steps into a todo list, and runs the other skills as the steps need them. It finishes with `verify-in-org` evidence and a PR body.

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
| `/sfstack:sf-mode` | Starting any non-trivial Salesforce task. Runs only when you type it. |
| `/sfstack:scaffold-trigger-action` | Adding automation to an object through TAF |
| `/sfstack:scaffold-selector` | Adding or extending a SOQL Lib selector |
| `/sfstack:verify-in-org` | Proving a change: validate or deploy, Apex tests, Jest, Code Analyzer |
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

## Agent

`sfstack:sf-agent` is the delegate `sf-mode` spawns for independent pieces of work. It reads `sf-mode` before doing anything.

## Autonomy

sfstack proceeds on its own with local edits, feature-branch commits, read-only queries, anything in a scratch org, and validate-only deploys to sandboxes. It always asks before deploying to a sandbox or production org, running any command against production (validate-only included, with Developer Edition treated as production), writing data or running anonymous Apex outside a scratch org, changing org settings, installing packages, or pushing a branch.

## Reference docs

The detailed standards live in [`resources/`](resources). Skills link to the section they rely on, so a change there reaches every skill that cites it.

- [Salesforce Development Best Practices](resources/Salesforce-Development-Best-Practices.md)
- [Salesforce Open-Source Frameworks Reference](resources/Salesforce-OpenSource-Frameworks-Reference.md)

Re-check the frameworks reference at every release, or at least every six months. Package version Ids are deliberately absent, so read them from each project's README at install time.

## Structure

```
.claude-plugin/plugin.json
agents/sf-agent.md
resources/                       reference docs (source of truth)
skills/
  sf-mode/SKILL.md               entry point
  sf-mode/playbooks/*.md
  principle-*/SKILL.md           one rule each
  apex-review/  lwc-review/  flow-review/
  scaffold-trigger-action/  scaffold-selector/
  verify-in-org/
```

## Development

From the repository root:

```
npm test            # validator unit tests
npm run validate    # check skill frontmatter, links, anchors, and the sf-mode index
claude plugin validate plugins/sfstack
```
