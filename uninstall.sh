#!/data/data/com.termux/files/usr/bin/bash
# uninstall.sh — removes the launcher, the patcher and Grok's programs. Your sign-in, settings and sessions in ~/.grok stay.
set -euo pipefail
PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"; BIN="${BIN:-$PREFIX/bin}"; G="${GROK_HOME:-$HOME/.grok}"; T="$HOME/.local/share/grok-build-termux"
for n in grok-build grok agent cursor-agent; do if [ "$(readlink -f "$BIN/$n" 2>/dev/null)" = "$T/launcher.sh" ]; then rm -f "$BIN/$n"; echo "removed $BIN/$n"; fi; done
for d in "$G/bin" "$HOME/.local/bin"; do for n in agent-host grok agent gork cursor-agent; do
  case "$(readlink "$d/$n" 2>/dev/null)" in *agent-host*|"$G"/bin/*) rm -f "$d/$n"; echo "removed $d/$n";; esac; done; done
rm -rf "$G"/downloads/agent-host-* "$G/runtime" "$T"
echo "Done. Left alone: your data in $G, /sdcard/.grokdns, /data/data/com.termux/ld and the glibc packages (other ports may use them)."
