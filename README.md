# work-plugins

A private Claude Code plugin marketplace for work.

## Plugins

| Plugin | Description |
| --- | --- |
| [sfstack](plugins/sfstack) | Salesforce delivery toolkit (Apex, LWC, Flow, integrations) |

## Install

```
/plugin marketplace add nt5141/work-plugins
/plugin install sfstack@work-plugins
```

Inside this repo, `.claude/settings.json` already registers the marketplace and enables `sfstack`.

## Layout

```
.claude-plugin/marketplace.json   marketplace catalog
.claude/settings.json             marketplace + plugin enablement for this repo
plugins/<name>/
  .claude-plugin/plugin.json      plugin manifest
  skills/<skill>/SKILL.md         skills
```

## Adding a plugin

1. Create `plugins/<name>/.claude-plugin/plugin.json`.
2. Add components at the plugin root (`skills/`, `commands/`, `agents/`, `hooks/`, `.mcp.json`).
3. Add an entry to `.claude-plugin/marketplace.json`.
