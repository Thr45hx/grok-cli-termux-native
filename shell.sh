#!/data/data/com.termux/files/usr/bin/sh
# shell.sh: the shell that Grok 2 starts commands with (installed as ~/agents/grok/bash and zsh, launcher.sh puts it into SHELL).
# Grok's own glibc programs have to run without Termux's exec helper. Commands need it: without it, scripts that begin with #!/usr/bin/env or
# #!/bin/bash do not start on Android. So it goes back on here, for the command only.
P=/data/data/com.termux/files/usr; n="${0##*/}"
if [ -z "${LD_PRELOAD:-}" ]; then
  for l in "$P/lib/libtermux-exec-ld-preload.so" "$P/lib/libtermux-exec.so"; do [ -f "$l" ] && { export LD_PRELOAD="$l"; break; }; done
fi
export SHELL="$P/bin/$n"; exec "$SHELL" "$@"
