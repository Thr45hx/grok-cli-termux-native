#!/data/data/com.termux/files/usr/bin/bash
# Grok Build on Termux (arm64), no proot, no root. Every start: unpack Grok's own runtime if an update brought a new one, make its Linux programs
# find Termux's glibc loader, give it a DNS file it can read, then start it. When there is nothing to do this takes well under a second.
P=/data/data/com.termux/files/usr; G="${GROK_HOME:-$HOME/.grok}"; T="$HOME/.local/share/grok-build-termux"; LD=/data/data/com.termux/ld
unset LD_PRELOAD                                       # Termux's preload is for Android programs, glibc ones cannot load it
B="$G/bin/agent-host"; H="$(readlink -f "$B" 2>/dev/null)"
[ -x "$H" ] || { echo "grok-build: nothing installed in $G, run install.sh again" >&2; exit 1; }
[ -e "$LD" ] || ln -sfn "$P/glibc/lib/ld-linux-aarch64.so.1" "$LD"

# 1. DNS. The main program is static and reads /etc/resolv.conf, which Android does not have (rooted phones may have one).
id="$(stat -c '%n %i %s %Y' "$H")"
if [ -s /etc/resolv.conf ]; then
  [ ! -e "$T/dns" ] || { "$T/termux-patch" dns-undo "$H" >/dev/null && rm -f "$T/dns"; }
else
  grep -qs '^nameserver' /sdcard/.grokdns || printf 'nameserver 8.8.8.8\nnameserver 8.8.4.4\n' > /sdcard/.grokdns 2>/dev/null ||
    echo "grok-build: cannot write /sdcard/.grokdns, so Grok will have no internet. Run termux-setup-storage and allow it." >&2
  if [ "$(cat "$T/dns" 2>/dev/null)" != "$id" ]; then "$T/termux-patch" dns "$H" >/dev/null && stat -c '%n %i %s %Y' "$H" > "$T/dns"; fi
fi

# 2. The runtime: Grok's own node, deno and sandbox are glibc programs.
R="$("$H" agent-host unpack 2>/dev/null </dev/null | tail -1)"; [ -d "$R" ] || R="$G/runtime"
find "$R" -type f -perm -u+x -size +100k -exec "$T/termux-patch" loader {} + >/dev/null

# 3. Certificates: Termux keeps them somewhere else than Linux.
[ -n "${SSL_CERT_FILE:-}" ] || export SSL_CERT_FILE="$P/etc/tls/cert.pem"; [ -n "${SSL_CERT_DIR:-}" ] || { mkdir -p "$T/certs"; export SSL_CERT_DIR="$T/certs"; }

# 4. Grok only looks for a browser in system folders, so tell it Termux's way to open the sign-in page.
[ -n "${BROWSER:-}" ] || ! command -v termux-open-url >/dev/null || export BROWSER="$(command -v termux-open-url)"
exec -a grok "$H" "$@"
