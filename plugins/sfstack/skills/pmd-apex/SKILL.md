---
name: pmd-apex
description: Run PMD static analysis on Apex with the sfstack ruleset through Salesforce Code Analyzer, and install that ruleset into a project. Every violation cites the sfstack principle it breaks. Use when checking Apex before review or a PR, when setting up Apex linting or CI, or when the user asks for PMD.
---

# PMD for Apex

The sfstack ruleset turns the Apex principles into PMD rules. Every rule's message ends with `(sfstack: principle-<name>)`, so each violation names the principle skill that explains the fix. The ruleset ships at [sfstack-apex-ruleset.xml](../../resources/pmd/sfstack-apex-ruleset.xml) with a matching [code-analyzer.yml](../../resources/pmd/code-analyzer.yml).

## 1. Detect

1. **Java.** `java -version` must show 11 or later. PMD runs on Java. If it's missing, report `not run: Java 11+ not found` and stop.
2. **Code Analyzer.** In `sf plugins --json`, the `@salesforce/plugin-code-analyzer` entry must have a `type` other than `jit`. A `jit` entry means it isn't installed, and running `sf code-analyzer` would install it on its own. Ask before installing it with `sf plugins install code-analyzer`. If the user declines, report `not run: code-analyzer not installed (user declined install)`.
3. **Config file.** Code Analyzer reads `code-analyzer.yml` or `code-analyzer.yaml` at the project root. Use whichever exists. Call it `<config>` below. Never create a second one next to it.
4. **Ruleset in the project.** Look in `<config>` for a `custom_rulesets` entry that points at an `sfstack-apex-ruleset.xml`. If the ruleset is missing, go to Install. If it's present and differs from the plugin's copy, go to Update.

## 2. Install

Ask before writing these files. They're added to the user's repo. If the user declines, report `not run: sfstack ruleset not installed (user declined)`.

1. Copy [sfstack-apex-ruleset.xml](../../resources/pmd/sfstack-apex-ruleset.xml) to `config/pmd/sfstack-apex-ruleset.xml`, but only if that file doesn't exist.
2. If there's no `<config>`, copy [code-analyzer.yml](../../resources/pmd/code-analyzer.yml) to the project root. If one exists, add `config/pmd/sfstack-apex-ruleset.xml` to its `engines.pmd.custom_rulesets` list, and keep everything else unchanged.
3. Fit the ruleset to the project's stack, and record each change as a line in the file's header comment in the form `Tailored: <rule> <removed|priority n> because <reason>`:
   - Read `sfstack.json` first ([Project stack](../sf-mode/SKILL.md#project-stack)). A framework that's off there counts as absent below, even if its classes are still in the project. Without the file, detect.
   - No SOQL Lib (`soql-lib` off, or no `SOQL.cls` or `extends SOQL`)? Remove `SoqlOutsideSelector`, or every query is flagged.
   - No Nebula Logger (`nebula-logger` off, or not detected)? Lower `AvoidDebugStatements` to priority 4, and change its message to `System.debug on a production path. Use the project's logging framework (sfstack: principle-log-with-nebula)`. Tell the user that sfstack expects a logging framework.
4. Optional, for editors: the same XML works as the ruleset for the PMD CLI and the Apex PMD VS Code extension.

## 3. Update

The project's copy may hold deliberate tailoring. Never replace it blindly.

1. Take the plugin's current ruleset and re-apply every `Tailored:` line from the project copy's header.
2. Show the user the diff between that result and the project's copy, then ask before writing it.
3. If the project copy has other edits that aren't recorded as `Tailored:` lines, keep them and say so. Don't guess what they meant.

## 4. Run

First, confirm the rules will actually run. A wrong or empty config makes Code Analyzer run nothing and still exit 0:

```bash
sf code-analyzer rules -c <config> -r "pmd:sfstack-apex" --output-file <scratch dir>/pmd-rules.json
```

If the `rules` list in that file is empty, the check is `fail: sfstack ruleset not loaded from <config>`. Stop here.

Then delete any old results file and run:

```bash
sf code-analyzer run -c <config> -r "pmd:sfstack-apex" -t <paths...> --output-file <scratch dir>/pmd-results.json
```

- `<paths>` are the changed `.cls` and `.trigger` files, or the package directories for a full scan.
- The `pmd:sfstack-apex` selector runs only the sfstack rules. The ruleset's name is added to each of its rules as a tag.
- The command exits 0 even when there are violations. A non-zero exit, a missing results file, or a results file whose `versions` has no `pmd` entry means PMD did not run. The check is then `fail: pmd did not run`, with the command's error output.

Read `violations` from the JSON and sort them by their `engine` field:

- **Engine errors.** Entries whose `rule` is `UninstantiableEngineError` have no file location. If the `engine` is `pmd`, PMD itself failed (for example, a ruleset that won't load): the check is `fail: <engine message>`. Any other engine, most often `flow`, which needs Python 3.10+, is an environment problem, not a code finding. List those once under **Environment notes**.
- **Findings.** Map Code Analyzer severity to the review levels: 1 or 2 is **Critical**, 3 is **Warning**, and 4 or 5 is **Suggestion**.

## 5. Report

Use the output format from [apex-review](../apex-review/SKILL.md), titled `## PMD: <scope>`. Each finding is `<file>:<line> — <rule>: <message>`. The message already names the principle, so read that principle's skill before suggesting a fix. In the summary, give counts per level and the top principle broken.

A Critical finding blocks a PR. Fix it, or record why it's a false positive. For a confirmed false positive, suppress it on the line with `// NOPMD <reason>`, or on the class with `@SuppressWarnings('PMD.<RuleName>')`. Always give a reason.

## 6. CI

Fail the build if the ruleset didn't load, then fail on Critical findings only:

```bash
sf code-analyzer rules -c code-analyzer.yml -r "pmd:sfstack-apex" --output-file pmd-rules.json
node -e "if (!require('./pmd-rules.json').rules.length) { console.error('sfstack ruleset not loaded'); process.exit(1); }"
sf code-analyzer run -c code-analyzer.yml -r "pmd:sfstack-apex" -t force-app --severity-threshold 2 --output-file pmd-results.html
```

Without the first two lines, an empty or wrong config makes the run check nothing and pass.

Without Python on the runner, the Flow engine error is reported at severity 1 and trips the threshold. Either install Python 3.10+ on the runner, or set `engines.flow.disable_engine: true` in the project's config when the project doesn't need Flow scanning.

**Reference:** [Suggested enforcement stack](../../resources/Salesforce-Development-Best-Practices.md#8-suggested-enforcement-stack), [Apex development](../../resources/Salesforce-Development-Best-Practices.md#5-apex-development).
