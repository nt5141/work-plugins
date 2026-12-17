---
name: principle-no-hard-coded-ids
description: Apply when about to type a record Id, record type or queue name, user-facing string, URL, or credential into Apex, LWC, or Flow. Read it from configuration instead.
---

# No hard-coded IDs

Ids differ between orgs, so a hard-coded Id breaks on deploy. Configuration lives in metadata that travels with the code.

**Check**
- No 15- or 18-character Id literals (regex `['"][a-zA-Z0-9]{15}(?:[a-zA-Z0-9]{3})?['"]` starting with a key prefix such as `001`, `005`, `00G`, `012`) in Apex, LWC, or Flow XML.
- Record types and queues are found by `DeveloperName` (`Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()`, or Get Records on `Group` by `DeveloperName`).
- Tunable values come from Custom Metadata (`__mdt`). User-facing text comes from Custom Labels.
- Endpoints and secrets come from Named Credentials or External Credentials ([principle-callouts-through-named-credentials](../principle-callouts-through-named-credentials/SKILL.md)).

**Reference:** [Security principles](../../resources/Salesforce-Development-Best-Practices.md#4-security-principles), [Flow best practices](../../resources/Salesforce-Development-Best-Practices.md#3-flow-best-practices).
