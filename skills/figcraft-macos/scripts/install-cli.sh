#!/usr/bin/env bash
# Install or replace figcraft-cli on macOS.
#
#   install-cli.sh                    # latest release
#   install-cli.sh --version 0.19.0   # the version that matches the app
#   install-cli.sh --zip ~/Downloads/figcraft-cli-0.19.0-macos-universal.zip
#
# Installs into ~/.figcraft/cli and links figcraft-cli into a folder already on
# PATH (~/.local/bin), falling back to /usr/local/bin or a PATH line in ~/.zshrc.
set -euo pipefail

INSTALL_DIR="$HOME/.figcraft/cli"
RELEASES_URL="https://github.com/storytold/figcraft/releases"
VERSION=""
ZIP=""
tmp=""

log() { printf '%s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }
cleanup() { if [ -n "$tmp" ]; then rm -rf "$tmp"; fi; }
trap cleanup EXIT

while [ $# -gt 0 ]; do
  case "$1" in
    --version) VERSION=${2#v}; shift 2 ;;
    --version=*) VERSION=${1#*=}; VERSION=${VERSION#v}; shift ;;
    --zip) ZIP=$2; shift 2 ;;
    --zip=*) ZIP=${1#*=}; shift ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) die "unknown argument: $1" ;;
  esac
done

if [ -z "$VERSION" ]; then
  # Prefer the version the installed app speaks; falling back to newest avoids a mismatch.
  app_bin=${FIGCRAFT_APP_BIN:-/Applications/FigCraft.app/Contents/MacOS/FigCraft}
  if [ -x "$app_bin" ]; then
    VERSION=$("$app_bin" --version 2>/dev/null | sed -n 's/^FigCraft \([0-9][^ ]*\).*/\1/p')
    [ -n "$VERSION" ] && log "Using the installed FigCraft version: $VERSION"
  fi
fi

if [ -z "$VERSION" ]; then
  # The /releases/latest redirect names the newest tag without the API rate limit.
  tag=$(curl -fsSL -o /dev/null -w '%{url_effective}' "$RELEASES_URL/latest" || true)
  VERSION=${tag##*/v}
  [ -n "$VERSION" ] || die "could not find the latest FigCraft release; pass --version"
fi

log "Installing figcraft-cli $VERSION into $INSTALL_DIR"

if [ -z "$ZIP" ]; then
  tmp=$(mktemp -d)
  ZIP="$tmp/figcraft-cli-$VERSION-macos-universal.zip"
  url="$RELEASES_URL/download/v$VERSION/figcraft-cli-$VERSION-macos-universal.zip"
  log "Downloading $url"
  curl -fL --retry 3 -o "$ZIP" "$url" || die "download failed; is version $VERSION published?"
fi

[ -f "$ZIP" ] || die "no such file: $ZIP"

extract="$INSTALL_DIR/.extract"
rm -rf "$extract" "$INSTALL_DIR.tmp"
mkdir -p "$extract"
unzip -q -o "$ZIP" -d "$extract" || die "could not unzip $ZIP"

bin=$(find "$extract" -type f -name figcraft-cli -perm -u+x | head -1)
[ -n "$bin" ] || die "the archive does not contain a figcraft-cli binary"

# Replace by move so a half-written binary never sits at the final path.
mkdir -p "$INSTALL_DIR"
mv "$bin" "$INSTALL_DIR/figcraft-cli.new"
chmod +x "$INSTALL_DIR/figcraft-cli.new"
mv -f "$INSTALL_DIR/figcraft-cli.new" "$INSTALL_DIR/figcraft-cli"
xattr -d com.apple.quarantine "$INSTALL_DIR/figcraft-cli" 2>/dev/null || true

# Keep the licences and README beside the binary; they ship in the same archive.
find "$extract" -type f ! -name figcraft-cli -exec cp {} "$INSTALL_DIR/" \;
rm -rf "$extract"

installed=$("$INSTALL_DIR/figcraft-cli" --version)
log "Installed: $installed"

# Put the command on PATH. ~/.local/bin is the usual per-user bin folder on macOS.
link_dir=""
if [ -d "$HOME/.local/bin" ]; then
  link_dir="$HOME/.local/bin"
elif [ -w /usr/local/bin ]; then
  link_dir=/usr/local/bin
else
  link_dir="$HOME/.local/bin"
  mkdir -p "$link_dir"
fi

ln -sf "$INSTALL_DIR/figcraft-cli" "$link_dir/figcraft-cli"

case ":$PATH:" in
  *":$link_dir:"*) ;;
  *)
    added=0
    for rc in "$HOME/.zshrc" "$HOME/.zprofile"; do
      [ -f "$rc" ] || continue
      grep -q 'figcraft-cli PATH' "$rc" && continue
      printf '\n# figcraft-cli PATH\nexport PATH="%s:$PATH"\n' "$link_dir" >>"$rc"
      log "Added $link_dir to PATH in $rc"
      added=1
    done
    if [ "$added" -eq 0 ] && ! grep -qs 'figcraft-cli PATH' "$HOME/.zshrc"; then
      printf '\n# figcraft-cli PATH\nexport PATH="%s:$PATH"\n' "$link_dir" >>"$HOME/.zshrc"
      log "Added $link_dir to PATH in $HOME/.zshrc"
    fi
    ;;
esac

log "Linked: $link_dir/figcraft-cli"
if ! command -v figcraft-cli >/dev/null 2>&1; then
  log "This shell does not see $link_dir yet; run: export PATH=\"$link_dir:\$PATH\""
fi
