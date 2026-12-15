# sfstack plugin design

Date: 2026-12-15. Status: approved.

## Intent

Make `sfstack` the Salesforce counterpart of pstack (Lauren Tan, cursor/plugins). One entry command matches a Salesforce task to a playbook. Short principle skills carry the team's standards. Verification skills prove the work in a real org. Any agent working in the team's Salesforce repos then follows the same standards and proves its work instead of claiming it.

## Goals

- `/sfstack:sf-mode` entry point that restates the goal, picks a playbook, copies its steps into a todo list, and routes to the other skills.
- Principle skills, one rule each, derived from `resources/Salesforce-Development-Best-Practices.md` and `resources/Salesforce-OpenSource-Frameworks-Reference.md`.
- Task skills for review, scaffolding, and in-org verification.
- An `sf-agent` delegate that reads `sf-mode` before any work.
- The two resource docs stay the reference. Skills link to their sections instead of copying them.

## Non-goals

- Depending on pstack. sfstack is standalone (decided).
- Cursor support. The marketplace targets Claude Code, so skills use Claude Code names (`Agent`, `TodoWrite`, `AskUserQuestion`) directly with no adapter.
- Model-routing setup like `/setup-pstack`.
- Hard-coding package version IDs, which change every release. Skills read them from each framework's README at install time.

## Anti-goals

- Skills that restate the resource docs in full, creating two sources that drift.
- A checklist plugin that never runs anything. Every code playbook ends in `verify-in-org` evidence, or states plainly why it could not run.
- Generated code that names framework APIs the reference marks as unverified (Apex Mockery classes, SOQL Lib security defaults) without telling the agent to confirm them against the source first.

## Approaches

| Approach | Trade-off | Picked |
|---|---|---|
| Layer on pstack | Reuses arena, interrogate, swarm. Forces every user to install pstack and its Cursor adapter. | No |
| Standalone, pstack-shaped | Self-contained, Claude Code native. Re-implements a small amount of process (playbooks, delegate agent). | **Yes** (user's choice) |
| Flat bag of task skills, no mode | Simplest. Loses routing and the verify-before-done discipline that makes pstack work. | No |

## Structure

```
plugins/sfstack/
  .claude-plugin/plugin.json
  README.md
  resources/                         the two reference docs (source of truth)
  agents/sf-agent.md                 delegate; reads sf-mode first
  skills/
    sf-mode/SKILL.md                 entry point, non-negotiables, principle index, playbook list
    sf-mode/playbooks/
      trigger-automation.md          new automation on an object via TAF
      apex-feature.md
      lwc-feature.md
      flow.md
      bug-fix.md
      org-investigation.md           read-only question about org or code
      refactor-to-framework.md       move legacy trigger/handler/inline SOQL onto TAF, SOQL Lib, Nebula
      opening-a-pr.md
    principle-bulkify/
    principle-logic-less-triggers/
    principle-selector-only-soql/
    principle-user-mode-security/
    principle-log-with-nebula/
    principle-inject-to-mock/
    principle-test-behavior/
    principle-no-hard-coded-ids/
    apex-review/                     existing (from setup-sfstack-structure), linked to principles
    lwc-review/
    flow-review/
    scaffold-trigger-action/         trigger + sObject Trigger Setting + action class + Trigger Action mdt + unit and DML tests
    scaffold-selector/               SOQL Lib selector + test
    verify-in-org/                   sf project deploy, sf apex run test, Jest, Code Analyzer; evidence report
```

## Decided

- Standalone, Claude Code native.
- The playbook, principle, and task skill lists above.
- The principle and playbook skills are invoked by `sf-mode` and the delegate, and by users directly when they want them. `sf-mode` sets `disable-model-invocation: true`, as `poteto-mode` does, so it only runs when typed.
- Existing `apex-review` is kept and updated to cite the principle skills and resource sections.

## Left to the builder

- Exact wording of each skill, within the rules above.
- Whether the review skills share an output format (recommended: yes, the format from `apex-review`).
- The `verify-in-org` evidence format and how it detects the project's target org (`sf config get target-org`, scratch org definition file).
- Bumping `plugin.json` to 0.2.0, filling in keywords, and updating the plugin and marketplace READMEs and descriptions.
