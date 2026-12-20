# work-plugins

A private plugin marketplace for work, compatible with both **Claude Code** and **Antigravity CLI**.

## Plugins

| Plugin | Description |
| --- | --- |
| [sfstack](plugins/sfstack) | Salesforce development stack: `/sfstack:sf-setup` to choose a project's frameworks, `/sfstack:sf-mode` playbooks, principles, review, scaffolding and in-org verification on TAF, Nebula Logger, SOQL Lib, Apex Mockery and HTTP callouts with HTTP Mock Lib |

## Install

### Claude Code

```
/plugin marketplace add nt5141/work-plugins
/plugin install sfstack@work-plugins
```

Inside this repo, `.claude/settings.json` already registers the marketplace and enables `sfstack`.

### Antigravity CLI

From a clone of this repo:

```
agy plugin install ./plugins/sfstack
```

Inside this repo, `.agents/plugins.json` already registers `plugins/` for automatic workspace discovery.

## Layout

```
.agents/plugins.json              workspace plugin discovery for Antigravity
.claude-plugin/marketplace.json   marketplace catalog for Claude Code
.claude/settings.json             marketplace + plugin enablement for Claude Code
plugins/<name>/
  .antigravity-plugin/plugin.json Antigravity plugin manifest
  .claude-plugin/plugin.json      Claude Code plugin manifest
  agents/<agent>.md               shared delegate agents
  skills/<skill>/SKILL.md         shared skills
```

## Adding a plugin

1. Create `plugins/<name>/.claude-plugin/plugin.json`.
2. Add components at the plugin root (`skills/`, `commands/`, `agents/`, `hooks/`, `.mcp.json`).
3. Add an entry to `.claude-plugin/marketplace.json`.

## License

MIT — see [LICENSE](LICENSE).
1. Create `plugins/<name>/.claude-plugin/plugin.json` and `plugins/<name>/.antigravity-plugin/plugin.json` with matching `name` and `version`.
2. Add components at the plugin root (`skills/`, `agents/`, `rules/`, `hooks.json`, `mcp_config.json`).
3. Add an entry to `.claude-plugin/marketplace.json` (`.agents/plugins.json` discovers everything under `plugins/` automatically).
4. Validate with both CLIs:
   ```
   npm test
   npm run validate
   claude plugin validate plugins/<name>
   agy plugin validate --strict plugins/<name>
   ```
