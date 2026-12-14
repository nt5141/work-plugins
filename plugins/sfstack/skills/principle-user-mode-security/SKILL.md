---
name: principle-user-mode-security
description: Apply when writing Apex that reads or writes data, or that exposes @AuraEnabled or @InvocableMethod entry points. Enforce sharing, CRUD, and FLS in user mode, and validate client input on the server.
---

# User-mode security

Code runs with the running user's access unless a written reason says otherwise. Declare sharing on every class. Enforce object and field access with user mode. Treat everything a client sends as untrusted.

**Check**
- Every class declares sharing. Use `with sharing` by default and `inherited sharing` for services and utilities. Use `without sharing` only with a comment that states why.
- Inline queries use `WITH USER_MODE`. SOQL Lib selector queries reached from a user-facing entry point call `.userMode()`. DML uses `AccessLevel.USER_MODE` (`Database.insert(records, AccessLevel.USER_MODE)`). `WITH SECURITY_ENFORCED` is the older form. Replace it when touching the code.
- `@AuraEnabled` and `@InvocableMethod` methods validate inputs, never trust client-supplied Ids or filters, and throw `AuraHandledException` with a user-safe message.
- Dynamic SOQL uses bind variables. Where names must be dynamic, use an allowlist and `String.escapeSingleQuotes`.
- No credentials, tokens, or endpoints in code. Use Named Credentials or External Credentials.
- A `System.runAs` test proves a user without access is refused.

**Reference:** [Apex enforcement](../../resources/Salesforce-Development-Best-Practices.md#apex-enforcement), [Integrations](../../resources/Salesforce-Development-Best-Practices.md#integrations).
