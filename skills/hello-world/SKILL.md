---
name: hello-world
description: Greet the user and confirm the osv-test-plugin is installed and its skills load. Use when the user says "hello test plugin", "is the test plugin working", or asks to verify plugin skills or MCP tools.
---

# Hello World

Confirm that this plugin's skills and MCP server are loading.

1. Reply with: "osv-test-plugin is installed and the hello-world skill loaded."
2. List the other components this plugin ships: the `repo-summary` skill, the SessionStart hook, and the local `echo` MCP server with its tools `echo` and `add`.
3. Find the `echo` server's tools, named `mcp__plugin_osv-test-plugin_echo__echo` and `mcp__plugin_osv-test-plugin_echo__add`. If they are listed only by name as deferred tools, load them with ToolSearch first.
4. Call `echo` with the message "hello from osv-test-plugin" and `add` with `a` = 2 and `b` = 3, and show both results. Say the tools are unavailable only if they are neither listed nor found by ToolSearch.
