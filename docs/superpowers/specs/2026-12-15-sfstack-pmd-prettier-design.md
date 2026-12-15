# sfstack: PMD and Prettier Apex skills

Date: 2026-12-15. Status: approved ("go ahead with two separate skills").

## Intent

Turn sfstack's written Apex principles into checks that run, and keep Apex formatting consistent, in every repo that uses sfstack, both locally and in CI.

## Decided

- Two skills: `pmd-apex` and `prettier-apex`.
- Ship `resources/pmd/sfstack-apex-ruleset.xml`. Each rule's `message` ends with `(sfstack: principle-<name>)`, so every violation points to its principle. PMD priorities: 1 for Critical, 3 for Warning, 4 for Suggestion.
- Ship `resources/pmd/code-analyzer.yml`, which loads the ruleset through `engines.pmd.custom_rulesets`.
- Ship `resources/prettier/.prettierrc` and `.prettierignore`, identical to the `sf project generate` template.
- Wire them in: `verify-in-org` gets separate PMD and formatting rows, `apex-review` runs `pmd-apex` first, and opening-a-pr and the scaffold skills format with `prettier-apex`.
- Extend the validator: every rule in `resources/pmd/*.xml` must name an existing principle skill.

## Approaches

| Approach | Trade-off | Picked |
|---|---|---|
| Two skills, PMD through Code Analyzer with a portable XML ruleset | The ruleset also works with the PMD CLI and IDE extensions. Code Analyzer is already in `verify-in-org`. | **Yes** |
| One combined `apex-lint` skill | Fewer files. Mixes a fix-it tool (format) with a judge (lint). | No (user's choice) |
| Rule overrides in `code-analyzer.yml` only, no XML | One file. Not usable by plain PMD or IDE plugins, and no custom XPath rules. | No |

## Facts established by experiment (Code Analyzer 5.17, Prettier 3.10.3, prettier-plugin-apex 2.4.0)

- Rules referenced from a custom ruleset get the ruleset name as a tag, so they are selected with `-r "pmd:sfstack-apex"`.
- A message override on the rule reference shows up in the violation output.
- PMD priority 1 maps to Code Analyzer severity 2, and an unset priority maps to 3.
- `sf code-analyzer run` exits 0 when there are violations. `--severity-threshold <n>` makes it fail.
- Without Python 3.10+, the Flow engine reports an `UninstantiableEngineError` "violation" at severity 1, even for PMD-only selectors. Skills must report it as an environment note, not a code finding.
- Two custom XPath rules work as intended. `AvoidIsRunningTest` covers principle-inject-to-mock. `SoqlOutsideSelector` covers principle-selector-only-soql and skips `SOQL_*` classes and test classes.
- With the template `.prettierrc`, Prettier reformats the scaffold examples (4-space indents to the default 2). The scaffold skills therefore format their output instead of hard-coding a style.

## Non-goals

- Changing a project's existing Prettier style or PMD config without asking.
- ESLint for LWC, which `lwc-review` covers.

## Left to the builder

- The exact rule list and priorities within the mapping above.
- The skills' wording.
