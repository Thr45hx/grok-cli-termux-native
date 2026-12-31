#!/data/data/com.termux/files/usr/bin/bash
# uninstall.sh: removes the launcher, the patcher and Grok's programs (1.x and 2.x). Your sign-in, settings and sessions in ~/.grok stay.
set -euo pipefail
: "${HOME:?}"; PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"; BIN="${BIN:-$PREFIX/bin}"; G="${GROK_HOME:-$HOME/.grok}"; D="$HOME/agents/grok"
if [ "$(readlink -f "$BIN/grok" 2>/dev/null)" = "$(readlink -f "$D/launcher.sh" 2>/dev/null)" ]; then rm -f "${BIN:?}/grok"; fi
other=0; [ ! -e "$HOME/.local/share/grok-build-termux/launcher.sh" ] || other=1      # grok-build-cli-termux-native uses the same 2.x files
rm -rf "${G:?}/versions" "${G:?}"/downloads/grok-1.*
for f in launcher.sh termux-patch grok-dns.py dns; do rm -f "${D:?}/${f:?}"; done; rm -rf "${D:?}/certs"; rmdir "$D" 2>/dev/null || true
if [ "$other" = 0 ]; then
  for d in "$G/bin" "$HOME/.local/bin"; do for n in agent-host grok agent gork cursor-agent; do
    case "$(readlink "$d/$n" 2>/dev/null)" in *agent-host*|*/downloads/grok-*|"$G"/bin/*|"$D"/launcher.sh) rm -f "${d:?}/${n:?}";; esac; done; done
  rm -rf "${G:?}"/downloads/agent-host-* "${G:?}/runtime"
else echo "grok-build-cli-termux-native is installed too, so Grok 2's own files stay."; fi
echo "Done. Left alone: your data in $G, /sdcard/.grokdns, /data/data/com.termux/ld and the glibc packages (other ports may use them)."
