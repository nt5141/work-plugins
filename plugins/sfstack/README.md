# sfstack

Salesforce delivery toolkit for Claude Code.

## Skills

| Skill | Use when |
| --- | --- |
| `apex-review` | Reviewing Apex classes, triggers and tests for governor limits, security and test quality |

## Structure

```
.claude-plugin/plugin.json
skills/
  apex-review/SKILL.md
```

Component folders (`skills/`, `commands/`, `agents/`, `hooks/`) live at the plugin root, not inside `.claude-plugin/`.
