# work-plugins

A private Claude Code plugin marketplace for work.

## Plugins

| Plugin | Description |
| --- | --- |
| [sfstack](plugins/sfstack) | Salesforce development stack: `/sfstack:sf-setup` to choose a project's frameworks, `/sfstack:sf-mode` playbooks, principles, review, scaffolding and in-org verification on TAF, Nebula Logger, SOQL Lib, Apex Mockery and HTTP callouts with HTTP Mock Lib |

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

## License

MIT — see [LICENSE](LICENSE).
