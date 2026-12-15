# Org investigation

A read-only question: how does X work, why does Y happen, where is Z used.

Read-only means no deploys, no data writes, no setting changes, and no package installs.

1. **Restate the question** and what would count as an answer.
2. **Search the source first.** `Grep` the `force-app` tree for the object, field, class, or label. For automation on an object, list its triggers, TAF Trigger Action records, and record-triggered Flows.
3. **Read the org when the source isn't enough.** Use `sf data query --query "<SOQL>" --target-org <org>`, with `--use-tooling-api` for metadata such as `ApexClass`, `FlowDefinitionView`, or `CustomField`. Use `sf project retrieve start --metadata <type>:<name> --output-dir <scratch dir>` to read metadata that isn't in source, keeping it out of the project folder.
4. **For runtime behavior,** read existing Nebula Logger entries (`Log__c`, `LogEntry__c`) or debug logs. Don't create data to trigger the behavior unless the user agrees.
5. **Answer** with file and line references and the exact queries you ran with their output.

**Reply:** the answer first, then the evidence, then what you couldn't confirm.
