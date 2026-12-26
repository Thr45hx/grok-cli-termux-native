#!/data/data/com.termux/files/usr/bin/bash
#
# install.sh — the new Grok Build CLI (Grok CLI + Cursor CLI in one), native on Termux (arm64). No proot, no root.
#
# Runs xAI's own installer (it checks the download's SHA-256), then adds what Android is missing: Termux's glibc, a small patcher and a launcher.
# Run it again at any time.
#
set -euo pipefail
say(){ printf '\033[1;34m[grok-build]\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m[grok-build] ERROR:\033[0m %s\n' "$*" >&2; exit 1; }

PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"; BIN="${BIN:-$PREFIX/bin}"
G="${GROK_HOME:-$HOME/.grok}"; T="$HOME/.local/share/grok-build-termux"
GLD="$PREFIX/glibc/lib/ld-linux-aarch64.so.1"
RAW="https://raw.githubusercontent.com/Thr45hx/grok-build-cli-termux-native/main"

[ "$PREFIX" = /data/data/com.termux/files/usr ] && [ -d "$PREFIX" ] || die "this is for the Termux app (com.termux)."
case "$(uname -m)" in aarch64|arm64) ;; *) die "arm64 only (found $(uname -m)).";; esac

# Termux from Google Play installs from termux.net, which has no glibc packages.
play=0; case "${TERMUX_VERSION:-}" in googleplay*) play=1;; esac
if grep -qsE '^[^#]*://termux\.net' "$PREFIX/etc/apt/sources.list" "$PREFIX"/etc/apt/sources.list.d/*; then play=1; fi
if [ "$play" = 1 ]; then die "this is Termux from Google Play (or a very old Termux). Its package source, termux.net, has no glibc, and this port needs glibc.
  Use Termux from https://f-droid.org/packages/com.termux/ or https://github.com/termux/termux-app/releases
  You have to uninstall the Google Play version first. That deletes everything in your Termux home folder, so back it up."; fi

SRC="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)"
if [ ! -f "$SRC/launcher.sh" ] || [ ! -f "$SRC/termux-patch.c" ]; then
  command -v curl >/dev/null || die "curl required to fetch the source files."
  SRC="$(mktemp -d)"; trap 'rm -rf "$SRC"' EXIT; say "Fetching source files…"
  for f in launcher.sh termux-patch.c; do curl -fsSL "$RAW/$f" -o "$SRC/$f" || die "fetching $f failed."; done
fi

need=""; for p in clang curl gzip ca-certificates findutils; do dpkg -s "$p" >/dev/null 2>&1 || need="$need $p"; done
if [ -n "$need" ]; then say "Installing$need…"; pkg update -y >/dev/null 2>&1 || true; pkg install -y $need >/dev/null </dev/null || die "pkg install failed."; fi
# glibc and gcc-libs for Grok's node and deno. openssl-glibc brings the DNS file that Termux's glibc reads.
need=""; for p in glibc gcc-libs-glibc openssl-glibc; do dpkg -s "$p" >/dev/null 2>&1 || need="$need $p"; done
if [ -n "$need" ]; then
  say "Enabling Termux's glibc packages…"
  pkg install -y glibc-repo >/dev/null || { pkg update -y || true; pkg install -y glibc-repo >/dev/null || die "glibc-repo not found. Run termux-change-repo, pick another mirror, then run this again."; }
  pkg update -y >/dev/null 2>&1 || true; pkg install -y $need >/dev/null </dev/null || die "glibc install failed."
fi
[ -f "$GLD" ] || die "glibc loader missing: $GLD"

say "Building the patcher…"
mkdir -p "$T"; clang -O2 -o "$T/termux-patch.new" "$SRC/termux-patch.c" || die "compiling termux-patch.c failed."; mv "$T/termux-patch.new" "$T/termux-patch"
install -m755 "$SRC/launcher.sh" "$T/launcher.sh"

say "Running xAI's installer (about 300 MB)…"
[ -s /etc/resolv.conf ] || grep -qs '^nameserver' /sdcard/.grokdns || printf 'nameserver 8.8.8.8\nnameserver 8.8.4.4\n' > /sdcard/.grokdns 2>/dev/null ||
  die "cannot write to /sdcard. Run termux-setup-storage, allow it, then run this again."
i="$(mktemp)"; curl -fsSL https://x.ai/cli/unified/install.sh -o "$i" || die "could not fetch xAI's installer."
# With ~/.local/bin already in PATH it does not edit .bashrc. Our commands go to $PREFIX/bin.
PATH="$PATH:$HOME/.local/bin" bash "$i" </dev/null || { rm -f "$i"; die "xAI's installer failed."; }; rm -f "$i"
[ -x "$G/bin/agent-host" ] || die "xAI's installer left no $G/bin/agent-host."

# grok-build always. The usual names only where no other program has them (for example an older grok).
ln -sfn "$T/launcher.sh" "$BIN/grok-build"; names="grok-build"
for n in grok agent cursor-agent; do
  if [ "$(readlink -f "$BIN/$n" 2>/dev/null)" = "$T/launcher.sh" ] || { [ ! -e "$BIN/$n" ] && [ ! -L "$BIN/$n" ]; }; then ln -sfn "$T/launcher.sh" "$BIN/$n"; names="$names, $n"; fi
done

say "Checking…"
v="$("$BIN/grok-build" --version 2>/dev/null | head -1)"; [ -n "$v" ] || die "installed, but it does not start. Please open an issue with the output of: grok-build --version"
r="$("$G/bin/agent-host" agent-host unpack 2>/dev/null | tail -1)"; n="$( (unset LD_PRELOAD; "$r/node/bin/node" --version) 2>&1 | head -1)"
case "$n" in v[0-9]*) ;; *) die "Grok's own node does not start: $n";; esac
say "$v, native, no proot. Its node is $n."
say "Start it with: $names"
say "Sign in: grok-build login"
