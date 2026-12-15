---
name: principle-bulkify
description: Apply when writing or reviewing Apex, triggers, or record-triggered Flow. Every path must handle 200 records with no SOQL, DML, or subflow inside a loop.
---

# Bulkify

Every trigger, method, and record-triggered Flow handles 200 records in one transaction. Query once, collect into maps and sets, and do one DML per object outside the loop.

**Check**
- No `[SELECT`, `SOQL.of(`, `insert`, `update`, `delete`, `upsert` or `Database.*` call inside a `for` or `while` body. Trace called methods too: a helper that queries is a query in the loop.
- Lookups use `Map<Id, SObject>` built from one query, not repeated queries for the same data.
- No `Trigger.new[0]` or other single-record assumption.
- In Flow, no Get Records, DML, or subflow element inside a Loop. Collect into a collection variable, then act once after the loop.
- A test inserts or updates 200 records through the real entry point and passes.

**Reference:** [Apex development](../../resources/Salesforce-Development-Best-Practices.md#5-apex-development), [Flow best practices](../../resources/Salesforce-Development-Best-Practices.md#3-flow-best-practices).
