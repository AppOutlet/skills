#!/usr/bin/env bash
# Prepare, inspect and stop a FigCraft control-mode session on macOS.
#
#   control-session.sh status       # what is running, versions, port state
#   control-session.sh start        # quit every instance, then start control mode
#   control-session.sh stop         # quit every instance
#
# Environment:
#   FIGCRAFT_CONTROL_PORT   port for --control (default 7979)
#   FIGCRAFT_APP_BIN        app binary (default /Applications/FigCraft.app/Contents/MacOS/FigCraft)
#   FIGCRAFT_CONTROL_DIR    control token folder (default ~/Library/Application Support/FigCraft/control)
set -euo pipefail

APP_BIN=${FIGCRAFT_APP_BIN:-/Applications/FigCraft.app/Contents/MacOS/FigCraft}
PORT=${FIGCRAFT_CONTROL_PORT:-7979}
CONTROL_DIR=${FIGCRAFT_CONTROL_DIR:-"$HOME/Library/Application Support/FigCraft/control"}
TOKEN_FILE="$CONTROL_DIR/$PORT.token"

log() { printf '%s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

app_pids() {
  pgrep -f "$APP_BIN" 2>/dev/null || true
}

app_version() {
  [ -x "$APP_BIN" ] || return 1
  "$APP_BIN" --version 2>/dev/null | head -1
}

cli_version() {
  command -v figcraft-cli >/dev/null 2>&1 || return 1
  figcraft-cli --version 2>/dev/null | head -1
}

port_listening() {
  lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1
}

quit_apps() {
  local pids i
  pids=$(app_pids)
  if [ -z "$pids" ]; then
    log "No FigCraft instance is running."
    return 0
  fi

  log "Asking FigCraft (pid $(echo "$pids" | tr '\n' ' ')) to quit…"
  log "Unsaved changes are kept in FigCraft's recovery copies; undo history is lost."
  osascript -e 'tell application "FigCraft" to quit' >/dev/null 2>&1 || true

  # A save prompt can keep the app alive; give the person a few seconds to answer it.
  for i in $(seq 1 16); do
    [ -z "$(app_pids)" ] && { log "FigCraft quit."; return 0; }
    sleep 0.5
  done

  log "Still running (probably a save dialog). Sending SIGTERM; FigCraft keeps recovery copies of unsaved files."
  pkill -TERM -f "$APP_BIN" >/dev/null 2>&1 || true
  for i in $(seq 1 8); do
    [ -z "$(app_pids)" ] && { log "FigCraft terminated."; return 0; }
    sleep 0.5
  done

  log "Sending SIGKILL. Unsaved changes reopen from FigCraft's recovery copies on the next start."
  pkill -KILL -f "$APP_BIN" >/dev/null 2>&1 || true
  sleep 1
  [ -z "$(app_pids)" ] || die "could not stop FigCraft (pids: $(app_pids | tr '\n' ' '))"
  log "FigCraft stopped."
}

start_app() {
  [ -x "$APP_BIN" ] || die "FigCraft is not installed at $APP_BIN"

  quit_apps

  if port_listening; then
    die "port $PORT is already in use by another process; stop it or set FIGCRAFT_CONTROL_PORT"
  fi

  log "Starting FigCraft in control mode on port $PORT"
  nohup "$APP_BIN" --control "$PORT" >/tmp/figcraft-control-$PORT.log 2>&1 &
  disown || true

  local i
  for i in $(seq 1 60); do
    if [ -f "$TOKEN_FILE" ] && port_listening; then
      log "FigCraft is up: $(app_version) (pid $(app_pids | tr '\n' ' '))."
      log "Control token: $TOKEN_FILE"
      return 0
    fi
    sleep 0.5
  done

  die "FigCraft did not open control port $PORT within 30s; see /tmp/figcraft-control-$PORT.log"
}

status() {
  local pids
  pids=$(app_pids)
  if [ -n "$pids" ]; then
    log "FigCraft running: pid $(echo "$pids" | tr '\n' ' ')"
    log "  app: $(app_version || echo 'unknown')"
  else
    log "FigCraft not running."
  fi

  if port_listening; then
    log "Control port $PORT: listening"
    if [ -f "$TOKEN_FILE" ]; then
      log "Token file: $TOKEN_FILE"
    else
      log "Token file: missing (the app may still be starting)"
    fi
  else
    log "Control port $PORT: closed"
  fi

  log "  cli: $(cli_version || echo 'figcraft-cli not found in PATH')"

  local av cv
  av=$(app_version 2>/dev/null | sed -n 's/^FigCraft \([0-9][^ ]*\).*/\1/p' || true)
  cv=$(cli_version 2>/dev/null | sed -n 's/^figcraft-cli \([0-9][^ ]*\).*/\1/p' || true)
  if [ -n "$av" ] && [ -n "$cv" ] && [ "$av" != "$cv" ]; then
    log "  WARNING: app $av and cli $cv differ; see references/troubleshooting.md"
  fi
}

case "${1:-}" in
  start) start_app ;;
  stop) quit_apps ;;
  status) status ;;
  *)
    printf 'usage: %s start|stop|status\n' "$0" >&2
    exit 2
    ;;
esac
