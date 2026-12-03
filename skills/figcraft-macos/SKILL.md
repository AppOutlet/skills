---
name: figcraft-macos
description: Prepare and drive FigCraft on macOS as a live design tool through its MCP server, so designs are created, edited, rendered and exported in the user's own FigCraft window. Load this skill whenever a request involves FigCraft, a .figcraft file, figcraft-cli, or asks to start, stop, attach to or automate FigCraft — even if the user never says "MCP", "control mode" or "CLI". Also load it before designing a screen or mockup the user expects to see in FigCraft.
---

# FigCraft on macOS

FigCraft is a desktop interface-design app. Agents drive it through `figcraft-cli`'s MCP server,
attached to a FigCraft window started with `--control 7979`. The user then watches every edit in
the app, and each batch lands in the normal undo history.

Two things make this flow fussy, and this skill exists mostly for them:

- **Order matters.** The MCP server connects to the app when it starts. If the app is not already
  listening on the control port, `figcraft-cli mcp --attach 7979` exits with
  `can't reach the FigCraft app`. Start the app first, then (re)connect the server.
- **Closed instances block the port.** A FigCraft instance that was started normally, or an old
  control-mode instance on another port, will not be the one that serves the agent. Close them all
  before starting the session.

Run `scripts/control-session.sh status` (paths in this skill are relative to this skill's folder)
to see what is running, which versions are installed, and whether the port is open. This skill
covers macOS; on Windows or Linux follow the same steps with the platform's install paths instead.

## Every session: prepare the control session

### 1. Check the tooling

```sh
test -x /Applications/FigCraft.app/Contents/MacOS/FigCraft && echo app ok
figcraft-cli --version
/Applications/FigCraft.app/Contents/MacOS/FigCraft --version
```

The app and the CLI must share a version (`0.19.0` and `0.19.0`; the app adds a build hash).
If `figcraft-cli` is missing, or the versions differ, load
[references/install-cli.md](references/install-cli.md) and install or replace the CLI before
going further. If FigCraft itself is missing, ask the user to install it — the skill cannot drive
an app that isn't there.

### 2. Tell the user before closing anything

Closing FigCraft closes every open design, including files the user has not saved. FigCraft keeps
recovery copies of unsaved changes and reopens them on the next start, but undo history and window
state are lost. Say what you are about to do and wait for an OK the first time in a session,
unless the user already asked for it ("restart FigCraft", "close it first"). Do not ask again
later in the same session unless the situation changed.

### 3. Close every instance and start control mode

```sh
scripts/control-session.sh start
```

The script asks FigCraft to quit gracefully, so a save dialog still gets a chance to appear; if
the app stays open past that, it sends SIGTERM and then SIGKILL. It then starts
`/Applications/FigCraft.app/Contents/MacOS/FigCraft --control 7979` in the background and waits
until the token file exists and the port accepts connections.

Equivalent by hand:

```sh
osascript -e 'tell application "FigCraft" to quit'
pkill -f '/Applications/FigCraft.app/Contents/MacOS/FigCraft'
nohup /Applications/FigCraft.app/Contents/MacOS/FigCraft --control 7979 >/tmp/figcraft-control-7979.log 2>&1 &
```

A window should appear. That is expected: the agent works in the user's window, not headlessly.
The harness owns the `figcraft-cli mcp` process — don't start that by hand in a shell.

### 4. Make sure the harness can reach the FigCraft MCP server

The harness needs a local (stdio) MCP entry that runs:

```sh
figcraft-cli mcp --attach 7979
```

Use the absolute path (`~/.figcraft/cli/figcraft-cli`) in harness config, because a
GUI-launched harness may not inherit the shell's `PATH`.

- OpenCode: `opencode mcp add figcraft --global -- ~/.figcraft/cli/figcraft-cli mcp --attach 7979`,
  then check `opencode mcp list`.
- Claude Code: `claude mcp add figcraft --scope user -- ~/.figcraft/cli/figcraft-cli mcp --attach 7979`.
- Anything else: add a local stdio server named `figcraft` with those command and arguments.

If the entry already exists and is correct, no change is needed. If this session started before
FigCraft was listening (the server failed with `can't reach the FigCraft app`), reconnect it:
re-run the add command — it rewrites the config, which makes the harness reload the server — or
reload the harness (OpenCode `/reload`, or a new session). See
[references/harness-setup.md](references/harness-setup.md) for per-harness detail and
troubleshooting.

Once connected, the FigCraft tools appear in the harness (`tools.figcraft.*` in OpenCode Code
Mode). Call a read-only one, such as `inspect_document` or `agent_folders`, to confirm it answers
before starting real work. If the tools are missing, say so and point at the reference file rather
than silently editing design files another way.

## Working in FigCraft

- Do the work through the MCP tools. `.figcraft` files are a JSON document format, but editing
  them on disk bypasses the window, the undo stack and the user's visibility — which is the point
  of this setup.
- Inspect before editing (`inspect_document`, select the page or frame), make changes with the
  layer/command tools, then inspect again and save when the user wants the file on disk.
- Prefer one deliberate batch per screen or component over many tiny edits; the user is watching
  and can undo a batch as one step.
- Leave FigCraft open when you are done. Closing it again discards the session the user may want
  to keep exploring.

## When something is off

Load [references/troubleshooting.md](references/troubleshooting.md) for version mismatches, a port
that is already taken, connection or token errors, tools that never appear, or a window that does
not open. Do not guess at fixes that involve deleting FigCraft's settings or design files.
