# Install or replace figcraft-cli (macOS)

Load this file only when `figcraft-cli --version` fails or reports a version that does not match
the installed FigCraft app. The rest of the skill assumes the CLI is on `PATH`.

FigCraft's MCP server is not part of the app bundle: it ships as a separate CLI download. macOS
does not include it in the `.dmg`, so a fresh FigCraft install always needs this step.

## Fast path

From this skill's folder:

```sh
scripts/install-cli.sh                      # the installed app's version, else the latest release
scripts/install-cli.sh --version 0.19.0     # pin a version explicitly
```

The script:

1. picks the release version — the installed app's version when the app is present, otherwise the
   newest release (or takes `--version` / `--zip PATH`),
2. downloads `figcraft-cli-<version>-macos-universal.zip` from
   <https://github.com/storytold/figcraft/releases>,
3. extracts it into `~/.figcraft/cli` (`figcraft-cli` plus its README and licence files),
4. replaces any older binary with a move, so the final path is never half-written,
5. links `figcraft-cli` into `~/.local/bin` (or `/usr/local/bin` when that is writable), adding a
   `PATH` line to `~/.zshrc` / `~/.zprofile` only when that folder is not already on `PATH`,
6. prints the installed version.

Open a new shell, or run the `export PATH=…` line it prints, then confirm:

```sh
figcraft-cli --version
```

The version must equal the app's base version:

```sh
/Applications/FigCraft.app/Contents/MacOS/FigCraft --version   # FigCraft 0.19.0 (929ccc1e…)
figcraft-cli --version                                          # figcraft-cli 0.19.0
```

## By hand

Use this when the script cannot run (offline machine, proxy, unusual `HOME`).

```sh
mkdir -p ~/.figcraft/cli
cd ~/.figcraft/cli
curl -fLO https://github.com/storytold/figcraft/releases/download/v0.19.0/figcraft-cli-0.19.0-macos-universal.zip
unzip -o figcraft-cli-0.19.0-macos-universal.zip
mv figcraft-cli-0.19.0-macos-universal/figcraft-cli .
chmod +x figcraft-cli
rm -rf figcraft-cli-0.19.0-macos-universal figcraft-cli-0.19.0-macos-universal.zip
mkdir -p ~/.local/bin
ln -sf ~/.figcraft/cli/figcraft-cli ~/.local/bin/figcraft-cli
```

`~/.local/bin` is not on macOS's default `PATH`. If `figcraft-cli` is not found afterwards, add
this to `~/.zshrc` and start a new shell:

```sh
export PATH="$HOME/.local/bin:$PATH"
```

Downloaded zip files do not carry the quarantine flag, so no Gatekeeper approval is normally
needed. If macOS still refuses to run the binary, check with
`xattr -l ~/.figcraft/cli/figcraft-cli` and remove `com.apple.quarantine` from it.

## Updating

FigCraft itself updates through the ArtCraft Launcher or by installing the new `.dmg` over the old
app. The CLI does not update itself: run `scripts/install-cli.sh` again, which replaces the binary
in place with the new app's version. Nothing else on the system needs to change.

If FigCraft and the CLI drift apart, the MCP connection usually still starts but commands fail or
behave unexpectedly. Fix the drift first — matching versions are the baseline this skill assumes:
update the CLI to the app's version, and ask the user to update the app when the CLI is the newer
one.

## Uninstall

```sh
rm -rf ~/.figcraft/cli ~/.local/bin/figcraft-cli
```

Remove the `# figcraft-cli PATH` block from `~/.zshrc` / `~/.zprofile` if the script added one.
