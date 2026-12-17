---
name: verify-in-org
description: Prove Salesforce changes work. Checks Apex formatting (Prettier) and the sfstack PMD rules, validates or deploys the changed metadata, runs the Apex and LWC Jest tests, and reports each check as pass, fail, or not run with verbatim output. Use before declaring Salesforce work done or opening a PR.
---

# Verify in org

A change is done when its checks ran against the real artifact and passed. "It compiles in my head" doesn't count. A check that couldn't run is reported as `not run: <reason>` and never counted as a pass.

## 1. Detect

Run these and record what they show:

1. **Scope.** The changed paths: `git diff --name-only <base>...HEAD` plus uncommitted changes, limited to the package directories in `sfdx-project.json`. List the Apex test classes for the changed classes (`<Class>Test`, `TA_<...>Test`, or classes that reference them).
2. **Target org.** `sf config get target-org --json`. If none is set, org checks are `not run: no target org`. Continue with the local checks.
3. **Org kind.** `sf org display --target-org <org> --json` gives the org's `username`, since `target-org` may be an alias. The org is a scratch org only if that username appears under `result.scratchOrgs` in `sf org list --json`. Otherwise run `sf data query --query "SELECT IsSandbox FROM Organization" --target-org <org>`. `true` means a sandbox, and `false` means production (Developer Edition included).
4. **Jest.** `package.json` has a `test:unit` script and LWC files changed.
5. **Static checks.** Run the Detect steps of [prettier-apex](../prettier-apex/SKILL.md) and [pmd-apex](../pmd-apex/SKILL.md). Each reports `not run: <reason>` when its tool, config, or Java is missing. Don't install anything without asking.

## 2. Run

Run in this order. Stop only when a failure makes the later checks meaningless, such as a compile error before tests.

**Static checks first.** They're local and fast, and they catch problems before an org round trip:

- **Formatting:** the Check step of [prettier-apex](../prettier-apex/SKILL.md) on the changed `.cls` and `.trigger` files.
- **PMD:** the Run step of [pmd-apex](../pmd-apex/SKILL.md) with the `pmd:sfstack-apex` selector on the changed files. It's a `fail` when there's any Critical finding. Warnings and Suggestions are listed, but they don't fail the check.

**Sandbox.** Use a validate-only deploy. It compiles the changes and runs the tests without saving anything:

```bash
sf project deploy validate --source-dir <changed paths...> --test-level RunSpecifiedTests --tests <TestClass1> --tests <TestClass2> --target-org <org> --wait 30 --json
```

**Production (Developer Edition included).** Ask the user first, even for a validate-only deploy. It runs tests in that org and holds its deploy queue. If the user declines, the org rows are `not run: production org, user declined`.

Never run `sf project deploy start` against a sandbox or production org without the user's approval ([sf-mode](../sf-mode/SKILL.md) Autonomy).

**Scratch org.** Deploy, then run the tests with coverage:

```bash
sf project deploy start --source-dir <changed paths...> --target-org <org> --wait 30 --json
sf apex run test --class-names <TestClass1> --class-names <TestClass2> --code-coverage --result-format human --wait 10 --target-org <org>
```

**LWC Jest**, when LWC changed:

```bash
npm run test:unit -- <changed lwc folders...>
```

If a package the change depends on is not installed in the target org, the deploy fails on missing types. The dependencies are the frameworks on in `sfstack.json` with `"install": "package"` ([Project stack](../sf-mode/SKILL.md#project-stack)), or, without the file, any of TAF, Nebula Logger, SOQL Lib, Apex Mockery and HTTP Mock Lib the changed code uses. Report that as `fail: dependency <name> not in org`, and don't try to install it. Source installs under `libs/` deploy with the change.

## 3. Report

End with this block, with output pasted verbatim. Trim long output to the failure lines and the summary lines, and say that you trimmed it.

```
## Verification: <scope>
Org: <alias> (<scratch|sandbox|production>), or none

| Check | Status | Command |
|---|---|---|
| Formatting | pass / fail: <n> files not formatted / not run: <reason> | <command> |
| PMD (sfstack ruleset) | pass (<c> Critical, <w> Warning, <s> Suggestion) / fail / not run: <reason> | <command> |
| Deploy or validate | pass / fail / not run: <reason> | <command> |
| Apex tests | pass (<n>/<n>, coverage <x>%) / fail / not run: <reason> | <command> |
| LWC Jest | ... | ... |

Environment notes: <engine errors from Code Analyzer, such as the Flow engine needing Python, or none>

### Output
<verbatim failures, per-class coverage, and summary lines>
```

A failed or skipped check is not a reason to stop reporting. Report every row.

Tests prove behavior only when they assert it. See [principle-test-behavior](../principle-test-behavior/SKILL.md).

**Reference:** [Suggested enforcement stack](../../resources/Salesforce-Development-Best-Practices.md#8-suggested-enforcement-stack), [Apex testing](../../resources/Salesforce-Development-Best-Practices.md#apex-testing).
