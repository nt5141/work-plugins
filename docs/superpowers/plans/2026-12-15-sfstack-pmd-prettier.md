# sfstack PMD and Prettier Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add `pmd-apex` and `prettier-apex` skills, with a principle-tagged PMD ruleset and Prettier templates, and wire them into the existing sfstack skills.

**Architecture:** Config files under `plugins/sfstack/resources/` are the single source. Skills install them into a target project and run them through Code Analyzer (PMD) or npm scripts (Prettier). The validator ties each PMD rule to a principle skill.

**Tech Stack:** PMD 7 via Salesforce Code Analyzer 5.17, Prettier 3 with prettier-plugin-apex 2, Node test runner.

**Spec:** `docs/superpowers/specs/2026-12-15-sfstack-pmd-prettier-design.md`

## Global Constraints

- Rule selector `pmd:sfstack-apex`. Ruleset `name="sfstack-apex"`.
- Every rule `message` ends with `(sfstack: principle-<name>)`, naming an existing `skills/principle-*` folder.
- PMD priorities: 1 (Critical), 3 (Warning), 4 (Suggestion).
- Prettier templates match the `sf project generate` output exactly. Scripts are `prettier` and `prettier:verify`.
- Skills ask before adding devDependencies, overwriting existing config, or installing `sf` plugins.
- `UninstantiableEngineError` is reported as an environment note, never as a code finding or a fail.

## Review Focus

1. A project that already has `.prettierrc` or a PMD ruleset. The skills must merge or ask, never overwrite. Covered by skill text.
2. A project without SOQL Lib or Nebula Logger. `SoqlOutsideSelector` and `AvoidDebugStatements` would flood it. `pmd-apex` removes or downgrades those rules on install. Covered by skill text.
3. A machine without Python, where the flow engine error appears. Covered by the experiment and skill text.
4. A ruleset rule whose principle tag is missing or misspelled. Covered by validator tests (Task 1).
5. `--severity-threshold` exiting non-zero only because of the engine error. Covered by skill text: decide from the JSON, not only the exit code.

---

### Task 1: Validator rule for PMD rulesets

**Files:** Modify `scripts/validate-plugin.mjs`, `scripts/validate-plugin.test.mjs`.

**Interfaces:** `checkPlugin` additionally checks `resources/pmd/*.xml`. For each `<rule ...>` start tag, the `message` attribute must match `/\(sfstack: (principle-[a-z-]+)\)/`, and `skills/<that name>/` must exist.

- [ ] Tests first:
  - `reports ruleset rule without principle`: a rule with `message="x"` gives one error containing `sfstack:`.
  - `reports unknown principle in ruleset`: `(sfstack: principle-nope)` with no such folder gives one error containing `principle-nope`.
  - `accepts tagged ruleset rule`: an existing principle folder gives `[]`.
- [ ] Run `npm test`. Expected: the 3 new tests fail.
- [ ] Implement. Run `npm test`. Expected: 11 pass.
- [ ] Commit `test: validate PMD ruleset principle tags`.

### Task 2: PMD ruleset, Code Analyzer config, and the `pmd-apex` skill

**Files:** Create `plugins/sfstack/resources/pmd/sfstack-apex-ruleset.xml`, `plugins/sfstack/resources/pmd/code-analyzer.yml`, `plugins/sfstack/skills/pmd-apex/SKILL.md`.

Rule mapping (category path `category/apex/<cat>.xml/<Rule>`):

| Principle | Rules (priority) |
|---|---|
| bulkify | performance/OperationWithLimitsInLoop (1), performance/OperationWithHighCostInLoop (3), errorprone/AvoidDirectAccessTriggerMap (1) |
| logic-less-triggers | bestpractices/AvoidLogicInTrigger (1) |
| user-mode-security | security/ApexCRUDViolation (1), ApexSharingViolations (1), ApexSOQLInjection (1), ApexCSRF (1), ApexInsecureEndpoint (1), ApexOpenRedirect (1), ApexXSSFromEscapeFalse (1), ApexXSSFromURLParam (1), ApexBadCrypto (1), ApexDangerousMethods (3) |
| no-hard-coded-ids | errorprone/AvoidHardcodingId (3), security/ApexSuggestUsingNamedCred (1) |
| log-with-nebula | performance/AvoidDebugStatements (3), errorprone/EmptyCatchBlock (1), bestpractices/QueueableWithoutFinalizer (3) |
| test-behavior | bestpractices/ApexUnitTestClassShouldHaveAsserts (1), ApexUnitTestShouldNotUseSeeAllDataTrue (1), ApexUnitTestMethodShouldHaveIsTestAnnotation (1), ApexUnitTestClassShouldHaveRunAs (3), ApexAssertionsShouldIncludeMessage (4), errorprone/TestMethodsMustBeInTestClasses (3) |
| inject-to-mock | custom XPath `AvoidIsRunningTest` (3) |
| selector-only-soql | custom XPath `SoqlOutsideSelector` (3) |

`pmd-apex` skill sections: Detect (Java and Code Analyzer present, existing config), Install (copy the ruleset to `config/pmd/`, create or merge `code-analyzer.yml`, drop `SoqlOutsideSelector` without SOQL Lib and `AvoidDebugStatements` without Nebula), Run (`sf code-analyzer run -c code-analyzer.yml -t <paths> -r "pmd:sfstack-apex" --output-file <tmp>.json`, then map severities 1-2 to Critical, 3 to Warning, and 4-5 to Suggestion), Report (the apex-review format, each finding citing its principle), CI (`--severity-threshold 2`).

- [ ] Write the three files. Run `npm run validate`. Expected: `ok`.
- [ ] Prove it: run the shipped config and ruleset with Code Analyzer against a fixture set covering each principle. Expected: every rule family fires on its bad fixture, and none fires on the good scaffold output.
- [ ] Commit `feat(sfstack): add pmd-apex skill and ruleset`.

### Task 3: Prettier templates and the `prettier-apex` skill

**Files:** Create `plugins/sfstack/resources/prettier/.prettierrc`, `plugins/sfstack/resources/prettier/.prettierignore`, `plugins/sfstack/skills/prettier-apex/SKILL.md`.

Skill sections: Detect (existing Prettier config, `prettier-plugin-apex` in `package.json`, the `prettier` and `prettier:verify` scripts), Set up (ask, then `npm install --save-dev prettier prettier-plugin-apex @prettier/plugin-xml`, copy the templates if absent, add the two scripts if absent), Format (`npx prettier --write <changed .cls/.trigger paths>`), Check (`npx prettier --check ...`, exit code is the result), CI (`npm run prettier:verify`).

- [ ] Write the files. Run `npm run validate`. Expected: `ok`.
- [ ] Prove it: with the shipped templates, run `--check` on the proof project (expect warnings), then `--write`, then `--check` (expect pass).
- [ ] Commit `feat(sfstack): add prettier-apex skill and templates`.

### Task 4: Wiring and docs

**Files:** Modify `skills/verify-in-org/SKILL.md` (replace the Code Analyzer row with `PMD (sfstack ruleset)` through `pmd-apex` and `Formatting` through `prettier-apex`), `skills/apex-review/SKILL.md` (step: run `pmd-apex` first and fold its findings in), `skills/sf-mode/SKILL.md` (Task skills list), `skills/sf-mode/playbooks/opening-a-pr.md` (format before committing), `skills/scaffold-trigger-action/SKILL.md` and `skills/scaffold-selector/SKILL.md` (format generated files), `plugins/sfstack/README.md` (skills table, requirements), `.claude-plugin/plugin.json` (0.3.0, keywords `pmd`, `prettier`).

- [ ] Edit. Run `npm test && npm run validate && claude plugin validate plugins/sfstack`. Expected: all pass.
- [ ] Commit `feat(sfstack): wire PMD and Prettier into verification and review`.
