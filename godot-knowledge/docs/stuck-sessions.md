# Troubleshooting unresponsive Claude Code sessions

Not the primary purpose of this repo, but kept here because a hung session is
exactly the moment you need the backup workflow. Two facts make hung sessions
low-stakes:

1. **Your files are fine.** A hung CLI does not corrupt the project directory.
   Everything on disk can be read, copied, and committed from a second
   terminal while the stuck session sits there.
2. **Conversation state is on disk too.** Session transcripts live under
   `~/.claude/projects/`, so killing the process does not lose the
   conversation — it can be resumed.

## Safe recovery sequence

From a *new* terminal:

```bash
# 1. Rescue first: commit/push (or at least copy) the project directory.
cd ~/path/to/stuck-project && git add -A && git commit -m "rescue" && git push

# 2. See what's actually running. Hung sessions are often a child process
#    (an MCP server or a background bash command) that never exited.
ps -ef | grep -i claude
ps -ef | grep -i mcp

# 3. Kill gently, then firmly.
kill <pid>            # give it a few seconds
kill -9 <pid>         # if it ignores SIGTERM

# 4. Check for leftover child processes the CLI spawned (watchers, dev
#    servers, MCP servers) and kill those too — a leftover child holding
#    stdio is a common reason a *new* session then misbehaves.

# 5. Sanity-check the installation, then resume the conversation.
claude doctor
cd ~/path/to/stuck-project && claude --resume
```

## Common causes worth checking

- **A background process that refuses to close** — long-running dev server or
  watcher started via the Bash tool. Look for orphaned children of the claude
  process (`ps -ef --forest`).
- **A hung MCP server** — a misconfigured or crashed MCP server can block the
  CLI at startup or mid-turn. Temporarily disable servers in `.mcp.json` /
  settings to bisect.
- **A hook that never exits** — check `hooks` in `.claude/settings.json`; a
  hook script that blocks on input will freeze every turn.
- **Terminal state, not the CLI** — if the terminal itself is wedged, `reset`
  in another tab, or just close the tab; then `claude --resume`.

If sessions hang reproducibly, run `claude doctor`, update the CLI
(`claude update` or reinstall), and file the pattern away in this document —
this file is the running log of what actually caused it and what fixed it.
