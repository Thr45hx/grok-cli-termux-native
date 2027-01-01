#!/data/data/com.termux/files/usr/bin/bash
#
# install.sh: xAI's Grok Build CLI (grok), native on Termux (arm64). No proot, no root. Run it again at any time.
#
#   bash install.sh             the current Grok, 2.x (Grok CLI and Cursor CLI in one)
#   bash install.sh 1.x         the newest 1.x        bash install.sh 1.0.122     exactly this version
#
set -euo pipefail
say(){ printf '\033[1;32m[grok-native]\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m[grok-native] ERROR:\033[0m %s\n' "$*" >&2; exit 1; }

PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"; BIN="${BIN:-$PREFIX/bin}"
G="${GROK_HOME:-$HOME/.grok}"; V="$G/versions"; D="$HOME/agents/grok"
RAW="https://raw.githubusercontent.com/Thr45hx/grok-cli-termux-native/main"
WANT="${1:-2.x}"; [ -n "${1:-}" ] || [ "${GROK_CHANNEL:-}" != stable ] || WANT=1.x
case "$WANT" in 2.x|1.x) ;; 1.*) printf '%s' "$WANT" | grep -qE '^1\.[0-9]+\.[0-9]+$' || die "bad version '$WANT'.";; *) die "use 2.x (default), 1.x or an exact 1.x version.";; esac

[ "$PREFIX" = /data/data/com.termux/files/usr ] && [ -d "$PREFIX" ] || die "this is for the Termux app (com.termux)."
case "$(uname -m)" in aarch64|arm64) ;; *) die "arm64 only (found $(uname -m)).";; esac
if [ "$WANT" = 2.x ]; then                                  # Termux from Google Play installs from termux.net, which has no glibc packages
  play=0; case "${TERMUX_VERSION:-}" in googleplay*) play=1;; esac
  if grep -qsE '^[^#]*://termux\.net' "$PREFIX/etc/apt/sources.list" "$PREFIX"/etc/apt/sources.list.d/*; then play=1; fi
  [ "$play" = 0 ] || die "this is Termux from Google Play (or a very old one). It has no glibc packages, and Grok 2 needs them.
  Stay on 1.x with:  bash install.sh 1.x
  Or use Termux from https://f-droid.org/packages/com.termux/ or https://github.com/termux/termux-app/releases (uninstalling the Play version deletes your Termux home folder, so back it up first)."
fi

SRC="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)"; tmp="$(mktemp -d)"; trap 'rm -rf "${tmp:?}"' EXIT
if [ ! -f "$SRC/launcher.sh" ] || [ ! -f "$SRC/shell.sh" ] || [ ! -f "$SRC/termux-patch.c" ]; then
  command -v curl >/dev/null || die "curl required to fetch the source files."; SRC="$tmp"; say "Fetching source files…"
  for f in launcher.sh shell.sh termux-patch.c; do curl -fsSL "$RAW/$f" -o "$SRC/$f" || die "fetching $f failed."; done
fi
packages(){                                                  # installs what is missing; a second try after a list update
  local need="" p; for p in "$@"; do dpkg -s "$p" >/dev/null 2>&1 || need="$need $p"; done
  if [ -z "$need" ]; then return 0; fi
  say "Installing$need…"
  if pkg install -y $need >/dev/null </dev/null; then return 0; fi
  pkg update -y >/dev/null 2>&1 || true
  pkg install -y $need >/dev/null </dev/null || die "installing$need failed. Run termux-change-repo, pick another mirror, then run this again."
}
packages clang curl gzip ca-certificates findutils
if [ "$WANT" = 2.x ]; then
  dpkg -s glibc-repo >/dev/null 2>&1 || { packages glibc-repo; pkg update -y >/dev/null 2>&1 || true; }
  packages glibc gcc-libs-glibc openssl-glibc              # for Grok's own node and deno; openssl-glibc brings the DNS file that Termux's glibc reads
fi

[ -s /etc/resolv.conf ] || grep -qs '^nameserver' /sdcard/.grokdns || printf 'nameserver 8.8.8.8\nnameserver 8.8.4.4\n' > /sdcard/.grokdns 2>/dev/null ||
  die "cannot write to /sdcard. Run termux-setup-storage, allow it, then run this again."

say "Building the patcher…"; mkdir -p "$D"
clang -O2 -o "$D/termux-patch.new" "$SRC/termux-patch.c" || die "compiling termux-patch.c failed."; mv "$D/termux-patch.new" "$D/termux-patch"

if [ "$WANT" = 2.x ]; then
  say "Running xAI's installer (about 330 MB)…"
  curl -fsSL https://x.ai/cli/unified/install.sh -o "$tmp/xai.sh" || die "could not fetch xAI's installer."
  # With ~/.local/bin already in PATH it does not edit .bashrc. The command goes to $PREFIX/bin.
  PATH="$PATH:$HOME/.local/bin" bash "$tmp/xai.sh" </dev/null || die "xAI's installer failed."
  case "$(readlink -f "$G/bin/grok")" in */agent-host-*-linux-aarch64) ;; *) die "xAI's installer did not make 2.x the current version.";; esac
else
  A=https://x.ai/cli; B=https://storage.googleapis.com/grok-build-public-artifacts/cli
  if [ "$WANT" = 1.x ]; then n="$(curl -fsSL -m 15 $A/stable 2>/dev/null || curl -fsSL -m 15 $B/stable)" || die "could not read the newest 1.x version."; else n="$WANT"; fi
  printf '%s' "$n" | grep -qE '^1\.[0-9]+\.[0-9]+$' || die "'$n' is not a 1.x version. Give an exact one, for example: bash install.sh 1.0.122"
  f="grok-$n-linux-aarch64"; mkdir -p "$G/downloads" "$G/bin" "$V"; say "Downloading grok $n…"
  curl -fsSL -m 900 "$A/$f" -o "$tmp/$f" || curl -fsSL -m 900 "$B/$f" -o "$tmp/$f" || die "download failed."
  chmod 700 "$tmp/$f"; mv "$tmp/$f" "$G/downloads/$f"; rm -f "${V:?}/${n:?}"; ln -sfn "../downloads/$f" "$G/bin/grok"
fi

install -m755 "$SRC/launcher.sh" "$D/launcher.sh"; install -m755 "$SRC/shell.sh" "$D/bash"; ln -sfn bash "$D/zsh"; rm -f "${D:?}/grok-dns.py" "${D:?}/dns"; ln -sfn "$D/launcher.sh" "$BIN/grok"; names=grok
if [ "$WANT" = 2.x ]; then
  # Coming from grok-build-cli-termux-native (now part of this repo): its command stays, its own files go.
  old="$HOME/.local/share/grok-build-termux"
  if [ -e "$old/launcher.sh" ]; then
    for n in grok-build agent cursor-agent; do case "$(readlink "$BIN/$n" 2>/dev/null)" in "$old"/*) ln -sfn "$D/launcher.sh" "$BIN/$n";; esac; done; rm -rf "${old:?}"
  fi
  # The Cursor CLI's names, only where no other program has them.
  for n in agent cursor-agent; do
    if [ "$(readlink -f "$BIN/$n" 2>/dev/null)" = "$(readlink -f "$D/launcher.sh")" ] || { [ ! -e "$BIN/$n" ] && [ ! -L "$BIN/$n" ]; }; then ln -sfn "$D/launcher.sh" "$BIN/$n"; names="$names, $n"; fi
  done
fi
say "Checking…"; v="$("$BIN/grok" --version 2>/dev/null </dev/null | head -1)"; [ -n "$v" ] || die "installed, but it does not start. Please open an issue with the output of: grok --version"
if [ "$WANT" = 2.x ]; then
  r="$("$G/bin/grok" agent-host unpack 2>/dev/null </dev/null | tail -1)"; n="$( (unset LD_PRELOAD; "$r/node/bin/node" --version) 2>&1 | head -1)"
  case "$n" in v[0-9]*) ;; *) die "Grok's own node does not start: $n";; esac
fi
w="$(command -v grok 2>/dev/null || true)"; [ -z "$w" ] || [ "$(readlink -f "$w")" = "$(readlink -f "$D/launcher.sh")" ] || say "Careful: another grok comes first in your PATH: $w"
say "$v, native, no proot."; say "Start it with: $names"
[ "$WANT" != 2.x ] || say "Sign in with: grok login (also if you come from 1.x). Settings and sessions stay. Back to 1.x: grok update --legacy-stable"
