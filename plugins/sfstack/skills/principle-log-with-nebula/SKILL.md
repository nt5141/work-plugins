---
name: principle-log-with-nebula
description: Apply when handling errors or adding diagnostics in Apex, LWC, or Flow. Log through Nebula Logger, save once per entry point, and never log secrets or PII.
---

# Log with Nebula

Production diagnostics go through Nebula Logger, not `System.debug`. Log entries are published as platform events, so they survive a rollback. Each entry point saves the log exactly once.

**Check**
- No `System.debug` on production paths. Use `Logger.error`, `Logger.warn`, `Logger.info`, or `Logger.debug`, with `.setRecordId(...)` where a record is involved.
- Each entry point (`@AuraEnabled` method, REST resource, batch `execute`, queueable `execute`, invocable) calls `Logger.saveLog()` once, in a `finally` block where an exception can escape.
- Triggers save once per transaction, not once per action. Individual TAF action classes never call `saveLog()`. Follow the project's existing save point, such as a TAF DML Finalizer or a last-ordered action that calls `Logger.saveLog()`. If the project has none, propose one and ask.
- Caught exceptions are logged with the exception object and then rethrown or turned into a meaningful result. There are no empty catch blocks.
- No log entry contains passwords, tokens, or unnecessary personal data.
- No logging inside tight loops, because platform event volume counts against limits.
- LWC uses the `logger` component. Flow uses the Logger invocable actions.

**Nebula managed package** (`nebula-logger` namespace `Nebula`): write `Nebula.Logger` and `Nebula.LogEntryEventBuilder`.

**When `nebula-logger` is off** in `sfstack.json` ([Project stack](../sf-mode/SKILL.md#project-stack)): keep the rules that don't need a logger. Caught exceptions are rethrown or turned into a meaningful result, never swallowed. Nothing logged anywhere contains secrets or unnecessary personal data. Nothing is logged inside tight loops. Drop the `Logger.*`, `saveLog()` and LWC/Flow logger checks. If the project has its own logging class, follow it, and don't suggest Nebula Logger.

**Reference:** [Nebula Logger](../../resources/Salesforce-OpenSource-Frameworks-Reference.md#3-nebula-logger), [Error and execution handling](../../resources/Salesforce-Development-Best-Practices.md#2-error-and-execution-handling).
