# grok-cli-termux-native

Run **xAI's Grok Build CLI (`grok`) natively on Termux** (Android, arm64). No proot, no root.

> **New: Grok 2.** xAI [merged](https://docs.x.ai/build/whats-new) the Grok CLI and the Cursor CLI into one program, version 2.x. This installer now sets up 2.x, and 1.x still works.
> **Already have 1.x from here?** Run the installer again. `grok update --channel unified` alone is not enough with the old launcher: it says it switched, but `grok` keeps starting 1.x.
> **Came here for the Cursor CLI, or had `grok-build-cli-termux-native`?** That repo is now part of this one, see [below](#coming-from-the-cursor-cli).

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/Thr45hx/grok-cli-termux-native/main/install.sh | bash
grok login
grok
```

Or clone the repo and run `bash install.sh`. For 1.x: `bash install.sh 1.x`, or an exact version like `bash install.sh 1.0.122`.

You need:

- Termux from [F-Droid](https://f-droid.org/packages/com.termux/) or [GitHub](https://github.com/termux/termux-app/releases). The Google Play version has no glibc packages, so only 1.x works there.
- Storage permission: run `termux-setup-storage` once. The DNS file lives on `/sdcard`.
- About 1 GB of free space for 2.x.
- A Grok or Cursor account.

The command is `grok`. With 2.x, `agent` and `cursor-agent` start the same program. They are only added if no other program has that name yet.

## Coming from 1.x

- **Sign in once more:** 2.x does not take over the 1.x sign-in. `grok login` opens the page in your browser. It starts on cursor.com, that is normal since the merge. You can sign in with either account.
- Your settings and sessions stay.
- With a Cursor sign-in, 2.0.25 did not support `--json-schema`. If your scripts need it, stay on 1.x.
- **Back to 1.x:** `grok update --legacy-stable`. The launcher always starts the version that Grok itself has marked as current.

## Coming from the Cursor CLI

The Cursor CLI (`agent`, `cursor-agent`) switches itself over to Grok 2. On Termux that ends with

```
Session creation failed: Grok's background service exited during startup (exit status: 126)
```

Run the installer above, it fixes that. If the switch has already happened, your sign-in stays.

**Had [grok-build-cli-termux-native](https://github.com/Thr45hx/grok-build-cli-termux-native)?** Run the installer above once. It replaces that port and removes its files. The command `grok-build` keeps working, and your sign-in, settings and sessions stay.

## Demo — Grok explaining its own install

Asked how it's running, Grok inspects its own launcher + binary on-device (Android 17, Pixel 9 Pro XL) and explains why a static musl ELF just runs — the kernel's `binfmt_elf` loader maps it directly, no dynamic linker, no proot, no qemu:

![Grok explains its native install](screenshots/grok-explains-native.png)

## What needs fixing on Android

| Problem | Versions | Fix |
|---|---|---|
| The main program is static and reads `/etc/resolv.conf`, which Android does not have, so it has no internet | 1.x and 2.x | The path becomes `/sdcard/.grokdns`, also exactly 16 letters. If a rooted phone has a real `/etc/resolv.conf`, the program stays original |
| Grok 2 unpacks its own Node, Deno and sandbox. They are Linux (glibc) programs and ask for `/lib/ld-linux-aarch64.so.1`. Without it: `Grok's background service exited during startup (exit status: 126)` | 2.x | The path becomes `/data/data/com.termux/ld`, a link to Termux's glibc loader. It is shorter, so size and date stay the same. Grok checks both and would put its own file back |
| Grok's own update (Ctrl+U, `grok update`) brings new, unpatched files | 1.x and 2.x | The launcher looks at every start and patches what is new |
| Android keeps its time zone in a form Grok 2 cannot read, so times in the window are in UTC | 2.x | The launcher passes the phone's current offset on. After a clock change, restart Grok |
| Scripts that begin with `#!/usr/bin/env` or `#!/bin/bash` do not start from Grok 2 (`bad interpreter`). Termux has a helper for that (`LD_PRELOAD`), but Grok's own glibc programs cannot run with it | 2.x | Grok starts commands with the shell named in `SHELL`. The launcher puts a small starter there, which turns the helper back on for the command only |

The 16-letter trick works for other programs too: [camoufox-termux-native](https://github.com/Thr45hx/camoufox-termux-native) uses it for a glibc Firefox.

## Files

- `install.sh`: installs everything, safe to run again
- `launcher.sh`: what `grok` starts (`~/agents/grok/launcher.sh`)
- `shell.sh`: the small starter for Grok's commands, installed as `~/agents/grok/bash`
- `termux-patch.c`: the patcher, built on your phone. It replaces the Python script of earlier versions
- `uninstall.sh`: removes the programs, keeps your sign-in, settings and sessions

## Tested

December 31, 2026, Grok 2.0.31 and 1.0.122 on a Pixel 11 Pro XL (Android 17), as a normal Termux user:

- a fresh install, and an install over an existing 1.x
- back to 1.x and forward to 2.x with xAI's own commands, settings and sessions kept
- an update with Grok's own updater, opening the sign-in page, uninstall
- with `~/.local/bin` first in PATH: xAI's installer puts its own `grok` there, the launcher takes it over
- a long session in 2.0.31 after signing in: reading files, searching, running commands, calling tools
- Grok running scripts that begin with `#!/usr/bin/env` and `#!/bin/bash`, before (fails) and after (works)
- an install over grok-build-cli-termux-native, and one where another program already had the name `agent`

Also on a Pixel 9 Pro XL (Android 17) with 2.0.25: a task with shell commands and file writes.

Both phones are rooted, so a report from one that never was would be great. Not tested: Grok's own sandbox, and zsh as your shell.

## More native Termux ports

[claude-code](https://github.com/Thr45hx/claude-code-termux-native) ·
[antigravity](https://github.com/Thr45hx/antigravity-cli-termux-native) ·
[opencode](https://github.com/Thr45hx/opencode-termux-native) ·
[copilot](https://github.com/Thr45hx/copilot-cli-termux-native) ·
[colab](https://github.com/Thr45hx/colab-cli-termux-native)

---

Unofficial, not affiliated with xAI. No Grok program is stored here, the installer downloads it from xAI. Built with AI help. [MIT](LICENSE), as is, no warranty.
