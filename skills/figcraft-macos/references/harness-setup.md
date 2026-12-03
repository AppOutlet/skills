# Connect the harness to FigCraft

Load this file when the FigCraft MCP tools are missing, when the harness reports the server as
failed, or when configuring a new agent harness.

## What to configure

A local (stdio) MCP server:

| Field | Value |
| --- | --- |
| name | `figcraft` |
| command | `/Users/<you>/.figcraft/cli/figcraft-cli` (absolute path) |
| arguments | `mcp --attach 7979` |

Use the absolute path: a harness launched from the Dock or another GUI does not inherit the
terminal's `PATH`, and the failure looks like "command not found" at server startup.

Why `--attach 7979` rather than plain `figcraft-cli mcp`: a window started with `--control` serves
its own control channel and does **not** join the ArtCraft Launcher's agents channel, so the
launcher-aware `mcp` mode cannot see it. Plain `figcraft-cli mcp` is headless — edits happen in a
process with no window, which defeats the purpose of this skill.

`--attach` connects lazily before each call and reconnects after the app restarts, so the harness
can keep one server process for a whole session even while the app is quit and reopened. It still
has to initialize once while the app is listening; starting the harness while FigCraft is closed
leaves the server dead until it is reloaded.

## OpenCode (V2)

```sh
opencode mcp add figcraft --global -- "$HOME/.figcraft/cli/figcraft-cli" mcp --attach 7979
opencode mcp list
```

`--global` writes to `~/.config/opencode/opencode.json`; omit it for a project-local server. The
equivalent config:

```jsonc
{
  "mcp": {
    "servers": {
      "figcraft": {
        "type": "local",
        "command": ["/Users/you/.figcraft/cli/figcraft-cli", "mcp", "--attach", "7979"],
        "codemode": true
      }
    }
  }
}
```

Config changes reload live. If the tools still do not appear in the running session, run `/reload`
or open a new session; `/mcps` shows the connection state. In Code Mode the tools live under
`tools.figcraft.*`.

## Claude Code

```sh
claude mcp add figcraft --scope user -- "$HOME/.figcraft/cli/figcraft-cli" mcp --attach 7979
claude mcp list
```

`--scope user` makes it available in every project; `--scope local` keeps it to the current one.

## Claude Desktop, Cursor, Codex, other MCP clients

Add a local stdio server to the client's MCP config (`claude_desktop_config.json`, `.cursor/mcp.json`,
`~/.codex/config.toml`, or the app's MCP settings screen):

```json
{
  "mcpServers": {
    "figcraft": {
      "command": "/Users/you/.figcraft/cli/figcraft-cli",
      "args": ["mcp", "--attach", "7979"]
    }
  }
}
```

Restart or reload the client after editing. Some clients need the user to press a reload button;
the agent should say which step remains rather than claim the tools are available.

## Ordering and recovery

1. FigCraft must be running with `--control 7979` **before** the MCP server initializes.
2. If the server started earlier and failed, its error is
   `can't reach the FigCraft app at 127.0.0.1:7979: Connection refused`. Start the app, then
   reconnect: re-run the `mcp add` command (rewriting config triggers a reload in OpenCode) or
   restart the client session.
3. Verify with a read-only call (`inspect_document`, `agent_folders`) and confirm it returns JSON
   rather than an error.

## Editing user configuration safely

- Prefer the harness's own CLI (`opencode mcp add`, `claude mcp add`) over hand-editing config; it
  preserves unrelated settings.
- If you must edit JSON, read the file first and merge — never replace the whole file.
- Do not change other MCP servers, providers or permissions while adding FigCraft.
- Report the exact config path touched so the user can review it.
