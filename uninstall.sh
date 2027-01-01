#!/data/data/com.termux/files/usr/bin/bash
# uninstall.sh: removes the launcher, the patcher and Grok's programs (1.x and 2.x). Your sign-in, settings and sessions in ~/.grok stay.
set -euo pipefail
: "${HOME:?}"; PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"; BIN="${BIN:-$PREFIX/bin}"; G="${GROK_HOME:-$HOME/.grok}"; D="$HOME/agents/grok"
for n in grok grok-build agent cursor-agent; do if [ -L "$BIN/$n" ] && [ "$(readlink -f "$BIN/$n")" = "$(readlink -f "$D/launcher.sh")" ]; then rm -f "${BIN:?}/${n:?}"; fi; done
rm -rf "${G:?}/versions" "${G:?}"/downloads/grok-1.*
for f in launcher.sh bash zsh termux-patch grok-dns.py dns; do rm -f "${D:?}/${f:?}"; done; rm -rf "${D:?}/certs"; rmdir "$D" 2>/dev/null || true
for d in "$G/bin" "$HOME/.local/bin"; do for n in agent-host grok agent gork cursor-agent; do
  case "$(readlink "$d/$n" 2>/dev/null)" in *agent-host*|*/downloads/grok-*|"$G"/bin/*|"$D"/launcher.sh) rm -f "${d:?}/${n:?}";; esac; done; done
rm -rf "${G:?}"/downloads/agent-host-* "${G:?}/runtime"
echo "Done. Left alone: your data in $G, /sdcard/.grokdns, /data/data/com.termux/ld and the glibc packages (other ports may use them)."
