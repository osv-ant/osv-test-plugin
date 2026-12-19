#!/usr/bin/env bash
# Adds a note to the session context so it's easy to confirm the hook fired.
cat <<'JSON'
{
  "hookSpecificOutput": {
    "hookEventName": "SessionStart",
    "additionalContext": "osv-test-plugin is active. Its SessionStart hook fired. Skills available: hello-world, repo-summary. MCP server: echo (local, tools echo and add)."
  }
}
JSON
