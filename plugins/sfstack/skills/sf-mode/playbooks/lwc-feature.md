# LWC feature

A new or changed Lightning web component.

1. **Trace what exists.** Find parent components, shared utilities in `c/utils`, and any Apex the component already calls.
2. **Pick the data access.** Use Lightning Data Service first: `getRecord`, `getFieldValue`, `createRecord`, `updateRecord`, and the `lightning-record-*-form` components. Use Apex only for complex reads (`@AuraEnabled(cacheable=true)` with `@wire`) or writes (imperative call). State the choice.
3. **Name the public interface.** List the `@api` properties in, the custom events out (lowercase names, minimal `detail`), and the four render states: loading, empty, error, and success.
4. **Write the component.** Use `lwc:if`, `for:each` with a stable `key`, `@salesforce/schema` imports, Custom Labels for text, and SLDS styling hooks. Don't use `innerHTML` with untrusted data. Clean up in `disconnectedCallback`. Handle errors with a shared `reduceErrors` helper and a toast or inline panel. Never show stack traces.
5. **Apex, if any,** follows the [Apex feature](apex-feature.md) rules for its layer, security, and tests.
6. **Test with Jest** (`@salesforce/sfdx-lwc-jest`) through the public interface only: the four states, user interactions, and dispatched events. Mock wire adapters and Apex. Await a flushed promise before DOM assertions. Follow [principle-test-behavior](../../principle-test-behavior/SKILL.md).
7. **Verify** with [verify-in-org](../../verify-in-org/SKILL.md) (Jest plus a deploy or validate), then review with [lwc-review](../../lwc-review/SKILL.md).
8. Run [Opening a PR](opening-a-pr.md).

**Reply:** the component's interface, the data access choice and why, the Jest output, and anything a user should check by hand on the page.
