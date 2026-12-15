---
name: verify-in-org
description: Prove Salesforce changes work. Validates or deploys the changed metadata, runs the Apex tests, LWC Jest tests and Code Analyzer, and reports each check as pass, fail, or not run with verbatim output. Use before declaring Salesforce work done or opening a PR.
---

# Verify in org

A change is done when its checks ran against the real artifact and passed. "It compiles in my head" doesn't count. A check that couldn't run is reported as `not run: <reason>` and never counted as a pass.

## 1. Detect

Run these and record what they show:

1. **Scope.** The changed paths: `git diff --name-only <base>...HEAD` plus uncommitted changes, limited to the package directories in `sfdx-project.json`. List the Apex test classes for the changed classes (`<Class>Test`, `TA_<...>Test`, or classes that reference them).
2. **Target org.** `sf config get target-org --json`. If none is set, org checks are `not run: no target org`. Continue with the local checks.
3. **Org kind.** `sf org display --target-org <org> --json` gives the org's `username`, since `target-org` may be an alias. The org is a scratch org only if that username appears under `result.scratchOrgs` in `sf org list --json`. Otherwise run `sf data query --query "SELECT IsSandbox FROM Organization" --target-org <org>`. `true` means a sandbox, and `false` means production (Developer Edition included).
4. **Jest.** `package.json` has a `test:unit` script and LWC files changed.
5. **Code Analyzer.** In `sf plugins --json`, find the entry named `@salesforce/plugin-code-analyzer`. It is installed only if that entry's `type` is not `jit`. A `jit` entry means it isn't installed, and running `sf code-analyzer` would install it automatically. In that case, don't run it. The check is `not run: code-analyzer not installed (sf plugins install code-analyzer)`. Install it only if the user agrees.

## 2. Run

Run in this order. Stop only when a failure makes the later checks meaningless, such as a compile error before tests.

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

**Code Analyzer**, when installed:

```bash
sf code-analyzer run --target <changed paths...> --view table
```

If a package the change depends on (TAF, Nebula Logger, SOQL Lib) is not installed in the target org, the deploy fails on missing types. Report that as `fail: dependency <name> not in org`, and don't try to install it.

## 3. Report

End with this block, with output pasted verbatim. Trim long output to the failure lines and the summary lines, and say that you trimmed it.

```
## Verification: <scope>
Org: <alias> (<scratch|shared>), or none

| Check | Status | Command |
|---|---|---|
| Deploy or validate | pass / fail / not run: <reason> | <command> |
| Apex tests | pass (<n>/<n>, coverage <x>%) / fail / not run: <reason> | <command> |
| LWC Jest | ... | ... |
| Code Analyzer | pass (0 violations at severity 1-2) / fail / not run: <reason> | ... |

### Output
<verbatim failures, per-class coverage, and summary lines>
```

A failed or skipped check is not a reason to stop reporting. Report every row.

Tests prove behavior only when they assert it. See [principle-test-behavior](../principle-test-behavior/SKILL.md).

**Reference:** [Suggested enforcement stack](../../resources/Salesforce-Development-Best-Practices.md#8-suggested-enforcement-stack), [Apex testing](../../resources/Salesforce-Development-Best-Practices.md#apex-testing).
