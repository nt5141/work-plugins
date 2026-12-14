---
name: lwc-review
description: Review Lightning web components for data access, security, performance, accessibility and Jest test quality. Use when the user asks to review, audit or check an LWC, or a pull request that changes force-app/**/lwc.
---

# LWC Review

Review the components the user points at. If none is given, review the changed files under `force-app/**/lwc/**` in the current git diff, and any Apex classes those components import.

## Process

1. List the components in scope. For each, read the `.js`, `.html`, `.css`, `.js-meta.xml`, and `__tests__/*.test.js` files.
2. Check each category below, noting file and line for every finding.
3. Review imported Apex with the [apex-review](../apex-review/SKILL.md) checklist.
4. Report in the shared output format.

## Checklist

**Data access**
- Apex used where Lightning Data Service would do (`getRecord`, `getFieldValue`, `createRecord`, `updateRecord`, `lightning-record-*-form`)
- Apex reads not marked `cacheable=true`, or writes made through `@wire`
- Field names as strings instead of `@salesforce/schema` imports

**Security** ([principle-user-mode-security](../principle-user-mode-security/SKILL.md))
- `innerHTML` or `lwc:dom="manual"` with data that isn't trusted. Use `lightning-formatted-rich-text` for HTML.
- Client-side checks with no server-side check behind them
- Hard-coded Ids or URLs ([principle-no-hard-coded-ids](../principle-no-hard-coded-ids/SKILL.md))

**Errors**
- Imperative Apex calls without `try/catch`, or a `@wire` that ignores `error`
- Stack traces or raw error objects shown to users. Use a shared `reduceErrors` helper and a toast or inline message.

**Rendering and performance**
- `if:true` or `if:false` instead of `lwc:if`
- `for:each` without a stable `key` (an index is not stable)
- Heavy work in getters, arrays or objects mutated in place instead of reassigned, and unguarded `renderedCallback` logic
- Input handlers without debounce, or large lists without pagination

**Lifecycle and events**
- Listeners or subscriptions set up without cleanup in `disconnectedCallback`
- DOM access in `constructor`
- Custom event names that aren't lowercase, large `detail` payloads, or `bubbles` and `composed` set without need

**Style, text and accessibility**
- User-facing text not in Custom Labels
- Hard-coded colors or fonts instead of SLDS styling hooks
- Missing labels, ARIA attributes, or keyboard support

**Tests** ([principle-test-behavior](../principle-test-behavior/SKILL.md))
- No Jest test, or tests that don't cover the loading, empty, error, and success states
- Tests that reach into private internals instead of `@api` properties, rendered DOM, and dispatched events
- No DOM and mock cleanup in `afterEach`, or DOM assertions made without awaiting a flushed promise

## Output format

Use the format from [apex-review](../apex-review/SKILL.md), titled `## LWC review: <scope>`, with the same severity meanings.

Do not modify code unless asked. Say what you could not check without running the component in an org.

**Reference:** [LWC development](../../resources/Salesforce-Development-Best-Practices.md#6-lwc-development), [LWC and web security](../../resources/Salesforce-Development-Best-Practices.md#lwc-and-web-security), [LWC testing](../../resources/Salesforce-Development-Best-Practices.md#lwc-testing).
