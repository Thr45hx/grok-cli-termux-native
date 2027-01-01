#!/data/data/com.termux/files/usr/bin/bash
# grok: xAI's Grok Build CLI on Termux (arm64), no proot, no root.
# Starts the version that Grok itself has marked as current (~/.grok/bin/grok): 2.x (Grok CLI and Cursor CLI in one) or 1.x. So Ctrl+U, `grok update`,
# `grok update --channel unified` (1.x to 2.x) and `grok update --legacy-stable` (back to 1.x) work as xAI describes them.
P=/data/data/com.termux/files/usr; G="${GROK_HOME:-$HOME/.grok}"; V="$G/versions"; LD=/data/data/com.termux/ld
D="$(dirname "$(readlink -f "$0")")"; cur="$(readlink -f "$G/bin/grok" 2>/dev/null)"
again="run the installer again: curl -fsSL https://raw.githubusercontent.com/Thr45hx/grok-cli-termux-native/main/install.sh | bash"
[ -x "$D/termux-patch" ] || { echo "grok: $D/termux-patch is missing, $again" >&2; exit 1; }

# Both versions are static programs that read /etc/resolv.conf. Android does not have it, so they get /sdcard/.grokdns. A rooted phone may have a real one.
dns() {   # dns FILE: only does something when the file is new or changed
  local id; id="$(stat -c '%n %i %s %Y' "$1")"
  if [ -s /etc/resolv.conf ] && grep -qs '^nameserver' /etc/resolv.conf; then
    [ "$(cat "$D/dns" 2>/dev/null)" = "native $id" ] || { "$D/termux-patch" dns-undo "$1" >/dev/null && echo "native $(stat -c '%n %i %s %Y' "$1")" > "$D/dns"; }
  else
    grep -qs '^nameserver' /sdcard/.grokdns || printf 'nameserver 8.8.8.8\nnameserver 8.8.4.4\n' > /sdcard/.grokdns 2>/dev/null ||
      echo "grok: cannot write /sdcard/.grokdns, so Grok will have no internet. Run termux-setup-storage and allow it." >&2
    [ "$(cat "$D/dns" 2>/dev/null)" = "sdcard $id" ] || { "$D/termux-patch" dns "$1" >/dev/null && echo "sdcard $(stat -c '%n %i %s %Y' "$1")" > "$D/dns"; }
  fi
}
# Grok only looks for a browser in system folders, so tell it Termux's way to open the sign-in page.
[ -n "${BROWSER:-}" ] || ! command -v termux-open-url >/dev/null || export BROWSER="$(command -v termux-open-url)"

# Android keeps its time zone in a form Grok cannot read, so it would show UTC.
if [ -z "${TZ:-}" ]; then
  z="$(date +%z)"; t="$(date +%Z)"; case "$t" in *[!A-Za-z]*|?|??) t="<$z>";; esac
  case "$z" in [-+][0-9][0-9][0-9][0-9]) s=-; [ "${z%????}" = + ] || s=; h="${z#?}"; export TZ="$t$s${h%??}:${h#??}";; esac
fi

case "$cur" in
*/agent-host-*-linux-aarch64)                              # ---- 2.x
  [ -e "$P/glibc/lib/ld-linux-aarch64.so.1" ] || { echo "grok: Grok 2 needs Termux's glibc. Please $again" >&2; exit 1; }
  [ -e "$LD" ] || ln -sfn "$P/glibc/lib/ld-linux-aarch64.so.1" "$LD"
  unset LD_PRELOAD                                         # Termux's preload is for Android programs, glibc ones cannot load it
  n=bash; [ "${SHELL##*/}" != zsh ] || [ ! -x "$P/bin/zsh" ] || n=zsh                # Grok starts commands with $SHELL: this one gives them the preload back
  [ ! -x "$D/$n" ] || export SHELL="$D/$n"
  dns "$cur"
  # Grok unpacks its own node, deno and sandbox. They are glibc programs: make them find Termux's loader (after an update they are new).
  R="$("$cur" agent-host unpack 2>/dev/null </dev/null | tail -1)"; [ -d "$R" ] || R="$G/runtime"
  find "$R" -type f -perm -u+x -size +100k -exec "$D/termux-patch" loader {} + >/dev/null
  [ -n "${SSL_CERT_FILE:-}" ] || export SSL_CERT_FILE="$P/etc/tls/cert.pem"; [ -n "${SSL_CERT_DIR:-}" ] || { mkdir -p "$D/certs"; export SSL_CERT_DIR="$D/certs"; }
  # xAI's installer puts its own links into ~/.local/bin. Where that comes first in PATH, `grok` would go past this launcher and break after an update.
  for n in grok agent gork cursor-agent; do l="$HOME/.local/bin/$n"; [ ! -L "$l" ] || case "$(readlink "$l")" in "$G"/bin/*|agent-host) ln -sfn "$D/launcher.sh" "$l";; esac; done
  exec -a grok "$cur" "$@" ;;
*/grok-*-linux-aarch64)                                    # ---- 1.x: a self-update only repoints ~/.grok/bin/grok, keep a copy in versions/
  n="${cur##*/grok-}"; n="${n%-linux-aarch64}"
  if [ -f "$cur" ] && printf '%s' "$n" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+$'; then
    mkdir -p "$V"; [ -f "$V/$n" ] || { cp -f "$cur" "$V/$n.tmp" && chmod 700 "$V/$n.tmp" && mv "$V/$n.tmp" "$V/$n"; }
    [ "$(cat "$V/.verified" 2>/dev/null)" = "$n" ] || printf '%s' "$n" > "$V/.verified"
  fi ;;
esac
n="$(cat "$V/.verified" 2>/dev/null)"; [ -n "$n" ] && [ -f "$V/$n" ] || n="$(ls -1 "$V" 2>/dev/null | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1)"
[ -n "$n" ] && [ -f "$V/$n" ] || { echo "grok: nothing installed in $G, $again" >&2; exit 1; }
dns "$V/$n"; exec "$V/$n" "$@"
