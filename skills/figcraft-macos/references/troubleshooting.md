# FigCraft troubleshooting

Load this file when the control session or the MCP tools misbehave. Work through the checks in
order; each one explains what the symptom actually means.

## First, always

```sh
scripts/control-session.sh status
```

It prints running instances, the app version, whether port 7979 is listening, the token file and
the CLI version. Most FigCraft problems resolve to one of those four facts being wrong.

## Version mismatch

| Symptom | Meaning |
| --- | --- |
| `figcraft-cli --version` differs from the app's base version | The two speak slightly different command sets; some tools or parameters fail. |

Ask the user to update the FigCraft app (ArtCraft Launcher, or install the newer `.dmg` over the
old app), and update the CLI yourself with `scripts/install-cli.sh --version <app version>`. Then
restart the control session so the new CLI is what the harness connects with. Do not paper over a
mismatch by disabling checks.

## Port 7979 is busy

`lsof -nP -iTCP:7979 -sTCP:LISTEN` names the process.

- Another FigCraft instance (possibly started earlier with `--control 7979` and left running):
  `scripts/control-session.sh start` closes FigCraft and takes the port.
- Some unrelated process owns the port: do not kill it. Start the app on another port
  (`FIGCRAFT_CONTROL_PORT=7980 scripts/control-session.sh start`) and point the MCP server at the
  same port (`mcp --attach 7980`).

## `can't reach the FigCraft app at 127.0.0.1:7979: Connection refused`

The app is not listening. Either it was never started in control mode (a normal launch does not
open the port), it was closed, or it is still starting. Check `scripts/control-session.sh status`,
start the session, then reconnect the MCP server. This is not a CLI bug.

## The app started but no window appears

Read `/tmp/figcraft-control-7979.log`. On macOS, graphics backends can fail at startup; try
`WGPU_BACKEND=metal /Applications/FigCraft.app/Contents/MacOS/FigCraft --control 7979`. Also check
that the app is not hidden behind other windows — the port stays open while minimised, but the
user cannot see the work.

## MCP tools are missing in the harness

1. `opencode mcp list` / `claude mcp list` — is `figcraft` configured and connected?
2. Is the command an absolute path that exists and is executable?
3. If the error is `can't reach the FigCraft app`, follow the ordering rule: start the app, then
   reload.
4. In OpenCode, `/mcps` shows state and `/reload` reloads servers; a brand-new session always
   reconnects.

If tools appear but the user sees nothing happening in the window, the server is headless: the
config is missing `--attach 7979`. Fix the harness entry, not the design file.

## `--attach` prints a deprecation notice

`--attach` still works and is the right mode for a `--control` window in this version. If a future
CLI release removes it, switch the harness entry to whatever the release notes recommend
(`figcraft-cli mcp --help` is the source of truth). Do not pre-emptively change a working setup.

## Commands fail with permission or path errors

An attached agent is confined by the app's automation roots, if the app was started with
`--automation-read-root` / `--automation-write-root`. Errors look like
`automation path rejected: … is outside the folders that may be written`. Work inside the allowed
folders, or ask the user before restarting the app without those flags. Do not try to bypass the
restriction.

## A save dialog blocks the restart

FigCraft asks before discarding unsaved changes. `control-session.sh` waits about eight seconds,
then escalates to SIGTERM/SIGKILL. Recovery copies reopen on the next start, but if the user is
present, it is kinder to let them click Save. If the dialog is stuck, ask the user to answer it
and rerun the start step.

## Undo or the window behaves oddly after a restart

The control session is a fresh app launch: previous undo history is gone, and the current document
may be an empty one. That is expected, not data loss — files are untouched unless you saved them.
Tell the user which file is open before continuing.

## Still stuck

The wiki documents the same setup and its limits:
<https://craft.wiki/apps/figcraft/ai-agents/> and
<https://craft.wiki/apps/connect-ai/overview/>. FigCraft's own docs are in
<https://github.com/storytold/figcraft/tree/main/docs> (`mcp.md`, `control-protocol.md`,
`cli.md`). Report reproducible problems at
<https://github.com/storytold/figcraft/issues>; never delete FigCraft's settings or design files as
a "fix".
