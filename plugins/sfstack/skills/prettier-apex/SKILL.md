---
name: prettier-apex
description: Format Apex classes and triggers with Prettier and prettier-plugin-apex, check formatting in CI, and set Prettier up in a Salesforce project that lacks it. Use after writing or generating Apex, before committing, or when the user asks to format Apex or set up Prettier.
---

# Prettier for Apex

Formatting is not a review topic. Prettier decides it, so diffs show only real changes. The standard Salesforce project template (`sf project generate`) already ships Prettier with `prettier-plugin-apex`. This skill uses that setup when it exists and adds it when it doesn't.

## 1. Detect

1. **Config.** A Prettier config at the project root: `.prettierrc`, `.prettierrc.json`, `.prettierrc.js`, `prettier.config.js`, or a `prettier` key in `package.json`.
2. **Plugin.** `prettier` and `prettier-plugin-apex` in `package.json` `devDependencies`, installed in `node_modules`. If `package.json` lists them but `node_modules` is missing, run `npm install` first.
3. **Scripts.** The template's `prettier` (write) and `prettier:verify` (check) scripts in `package.json`.

If all three are present, skip to Format. The project's config wins. Never change its style options, such as `tabWidth` or `printWidth`, unless the user asks.

## 2. Set up (only what's missing)

Ask before changing the project's dependencies or adding files.

1. Install the dev dependencies:

   ```bash
   npm install --save-dev prettier prettier-plugin-apex @prettier/plugin-xml
   ```

2. If there's no Prettier config, copy the template files: [.prettierrc](../../resources/prettier/.prettierrc) and [.prettierignore](../../resources/prettier/.prettierignore). They match the `sf project generate` output, which loads `prettier-plugin-apex` and `@prettier/plugin-xml` and routes LWC templates to the `lwc` parser. If a config exists but doesn't load `prettier-plugin-apex`, add it to that config's `plugins` list.
3. If the scripts are missing, add the template's versions to `package.json`:

   ```json
   "prettier": "prettier --write \"**/*.{cls,cmp,component,css,html,js,json,md,page,trigger,xml,yaml,yml}\"",
   "prettier:verify": "prettier --check \"**/*.{cls,cmp,component,css,html,js,json,md,page,trigger,xml,yaml,yml}\""
   ```

## 3. Format

Format only the files you changed, so unrelated files stay out of the diff:

```bash
npx prettier --write <changed .cls and .trigger paths...>
```

Run it after generating code ([scaffold-trigger-action](../scaffold-trigger-action/SKILL.md), [scaffold-selector](../scaffold-selector/SKILL.md)) and before every commit. Formatting the whole repo for the first time is a separate change. Propose it as its own commit, and don't mix it into a feature.

## 4. Check

```bash
npx prettier --check <changed .cls and .trigger paths...>
```

Exit code 0 means pass. Exit code 1 lists the files that need formatting: that's `fail: <n> files not formatted`. Exit code 2 means Prettier itself failed, for example on a syntax error that `prettier-plugin-apex` can't parse. Report that as `fail: parse error in <file>`, because the file also won't compile.

## 5. CI

```bash
npm run prettier:verify
```

Add it to the pipeline next to the [pmd-apex](../pmd-apex/SKILL.md) check.

**Reference:** [Apex development](../../resources/Salesforce-Development-Best-Practices.md#5-apex-development), [Suggested enforcement stack](../../resources/Salesforce-Development-Best-Practices.md#8-suggested-enforcement-stack).
