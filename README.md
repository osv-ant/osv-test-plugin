<p align="center"><img src="logo.svg" width="96" alt="osv-test-plugin logo"></p>

# osv-test-plugin

A small Claude Code plugin for testing plugin install, review, and MCP submission flows.

## What's inside

| Component | Path | Purpose |
|---|---|---|
| Skill: `hello-world` | `skills/hello-world/SKILL.md` | Confirms skills load; calls the MCP server's `echo` and `add` tools |
| Skill: `repo-summary` | `skills/repo-summary/SKILL.md` | Quick orientation to the current repo |
| Hook: SessionStart | `hooks/hooks.json` → `hooks-handlers/session-start.sh` | Injects a note into context so you can see the hook fired |
| MCP server: `echo` | `.mcp.json` → `servers/echo-server.sh` | Tiny stdio MCP server in plain bash with two read-only tools, `echo` and `add`, each with tool annotations; no packages downloaded |
| Icon | `logo.svg` (`icon` in `plugin.json`) | Plugin icon, 128×128 |

The hook and the MCP server run with `bash`. On Windows, install [Git for Windows](https://git-scm.com/download/win) so that `bash` is available.

## Install

```
/plugin marketplace add osv-ant/osv-test-plugin
/plugin install osv-test-plugin@osv-test-plugin
```

Then start a new session and ask "is the test plugin working?".

Installed copies stay on the version in `.claude-plugin/plugin.json`, so bump it there (and only there) whenever you change the plugin, or `/plugin update` won't pick the change up.

## Try the MCP server by hand

The `echo` server speaks newline-delimited JSON-RPC on stdin and stdout:

```bash
printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"cli","version":"1"}}}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' \
  '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"add","arguments":{"a":2,"b":3}}}' \
  | bash servers/echo-server.sh
```

## Privacy

See [PRIVACY.md](PRIVACY.md).

## License

MIT
