---
name: pmd-apex
description: Run PMD static analysis on Apex with the sfstack ruleset through Salesforce Code Analyzer, and install that ruleset into a project. Every violation cites the sfstack principle it breaks. Use when checking Apex before review or a PR, when setting up Apex linting or CI, or when the user asks for PMD.
---

# PMD for Apex

The sfstack ruleset turns the Apex principles into PMD rules. Every rule's message ends with `(sfstack: principle-<name>)`, so each violation names the principle skill that explains the fix. The ruleset ships at [sfstack-apex-ruleset.xml](../../resources/pmd/sfstack-apex-ruleset.xml) with a matching [code-analyzer.yml](../../resources/pmd/code-analyzer.yml).

## 1. Detect

1. **Java.** `java -version` must show 11 or later. PMD runs on Java. If it's missing, report `not run: Java 11+ not found` and stop.
2. **Code Analyzer.** In `sf plugins --json`, the `@salesforce/plugin-code-analyzer` entry must have a `type` other than `jit`. A `jit` entry means it isn't installed, and running `sf code-analyzer` would install it on its own. Ask before installing it with `sf plugins install code-analyzer`. If the user declines, report `not run: code-analyzer not installed`.
3. **Ruleset in the project.** Look for `code-analyzer.yml` at the project root and a `custom_rulesets` entry that points at an `sfstack-apex-ruleset.xml`. If the ruleset is missing, go to Install. If it's present, compare it with the plugin's copy. If they differ, say so and ask before updating.

## 2. Install

Ask before writing these files. They're added to the user's repo.

1. Copy [sfstack-apex-ruleset.xml](../../resources/pmd/sfstack-apex-ruleset.xml) to `config/pmd/sfstack-apex-ruleset.xml`.
2. If there is no `code-analyzer.yml` at the project root, copy [code-analyzer.yml](../../resources/pmd/code-analyzer.yml) there. If one exists, add `config/pmd/sfstack-apex-ruleset.xml` to its `engines.pmd.custom_rulesets` list, and keep everything else.
3. Fit the ruleset to the project's stack:
   - No SOQL Lib (`SOQL.cls` or `extends SOQL`)? Remove the `SoqlOutsideSelector` rule, or every query is flagged.
   - No Nebula Logger? Keep `AvoidDebugStatements`, but tell the user that sfstack expects a logging framework.
   - Note each removal in the file's header comment, so the next reader knows why.
4. Optional, for editors: the same XML works as the ruleset for the PMD CLI and the Apex PMD VS Code extension.

## 3. Run

```bash
sf code-analyzer run -c code-analyzer.yml -r "pmd:sfstack-apex" -t <paths...> --output-file <scratch dir>/pmd-results.json
```

- `<paths>` are the changed `.cls` and `.trigger` files, or the package directories for a full scan.
- The `pmd:sfstack-apex` selector runs only the sfstack rules. The ruleset's name is added to each of its rules as a tag.
- The command exits 0 even when there are violations. Read the JSON.

Read `violations` from the JSON and sort them:

- **Engine errors.** Entries whose `rule` is `UninstantiableEngineError` have no file location. They are environment problems, not code findings. The common one is the Flow engine, which needs Python 3.10+. List them once under **Environment notes**. If the `pmd` engine itself failed (for example, a ruleset that won't load), the check is `fail: ruleset did not load` with the engine's message.
- **Findings.** Map Code Analyzer severity to the review levels: 1 or 2 is **Critical**, 3 is **Warning**, and 4 or 5 is **Suggestion**.

## 4. Report

Use the output format from [apex-review](../apex-review/SKILL.md), titled `## PMD: <scope>`. Each finding is `<file>:<line> — <rule>: <message>`. The message already names the principle, so read that principle's skill before suggesting a fix. In the summary, give counts per level and the top principle broken.

A Critical finding blocks a PR. Fix it, or record why it's a false positive. For a confirmed false positive, suppress it on the line with `// NOPMD <reason>`, or on the class with `@SuppressWarnings('PMD.<RuleName>')`. Always give a reason.

## 5. CI

Fail the build on Critical findings only:

```bash
sf code-analyzer run -c code-analyzer.yml -r "pmd:sfstack-apex" -t force-app --severity-threshold 2 --output-file pmd-results.html
```

Without Python on the runner, the Flow engine error is reported at severity 1 and trips the threshold. Either install Python 3.10+ on the runner, or set `engines.flow.disable_engine: true` in the project's `code-analyzer.yml` when the project doesn't need Flow scanning.

**Reference:** [Suggested enforcement stack](../../resources/Salesforce-Development-Best-Practices.md#8-suggested-enforcement-stack), [Apex development](../../resources/Salesforce-Development-Best-Practices.md#5-apex-development).
