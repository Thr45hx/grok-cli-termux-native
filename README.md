# grok-build-cli-termux-native

Run the new **Grok Build CLI** (2.x, formerly the **Cursor CLI**) natively on Termux (Android, arm64). No proot, no root.

The Cursor CLI now switches itself over to Grok Build. On Termux that ends with

```
Session creation failed: Grok's background service exited during startup (exit status: 126)
```

This port fixes that, and it keeps working after `grok-build update`.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/Thr45hx/grok-build-cli-termux-native/main/install.sh | bash
grok-build login
grok-build
```

Or clone the repo and run `bash install.sh`. You need:

- Termux from [F-Droid](https://f-droid.org/packages/com.termux/) or [GitHub](https://github.com/termux/termux-app/releases). The Google Play version has no glibc packages.
- Storage permission: run `termux-setup-storage` once. The DNS file lives on `/sdcard`.
- About 1 GB of free space.
- A Grok or Cursor account.

The command is `grok-build`. `grok`, `agent` and `cursor-agent` are added too, but only if no other program has that name yet.

## Coming from the Cursor CLI?

Just install this. Grok Build picks up the Cursor CLI's sign-in if it already switched over on your phone.

For the older Grok CLI 1.x there is [grok-cli-termux-native](https://github.com/Thr45hx/grok-cli-termux-native). Both can be installed at the same time.

## What was wrong, and the fix

The installer runs xAI's own installer, which checks the download's SHA-256. Then the launcher takes care of three things at every start:

| Problem | Fix |
|---|---|
| Grok unpacks its own Node, Deno and sandbox. They are Linux (glibc) programs and ask for `/lib/ld-linux-aarch64.so.1`, which Android does not have | That text is overwritten with `/data/data/com.termux/ld`, a link to Termux's glibc loader |
| `patchelf` does not help: it changes the file size. Grok compares size and date and puts its own file back | The new path is shorter than the old one, so it fits in place. Size and date stay the same |
| The main program reads `/etc/resolv.conf`, which does not exist on Android, so it has no internet | The path becomes `/sdcard/.grokdns`, also exactly 16 letters |

An update brings new files, so the launcher first lets Grok unpack them and then patches them. When there is nothing to do, a start takes about 0.3 seconds.

## Files

- `install.sh`: installs everything, safe to run again
- `launcher.sh`: what `grok-build` starts
- `termux-patch.c`: the patcher, built on your phone. `dns-undo` gives back the original main program
- `uninstall.sh`: removes the programs, keeps your sign-in and sessions

## Tested

Grok Build 2.0.25 on a Pixel 9 Pro XL, Android 17: clean install, opening the sign-in page, a task with shell commands and file writes, an update (simulated: original program back, nothing unpacked), uninstall. All of it as a normal Termux user. The phone is rooted, though, so a report from one that never was would be great.

Not tested: Grok's own sandbox. Shell commands start without Termux's exec helper, so scripts beginning with `#!/usr/bin/env` have to be called as `bash script.sh`.

## More native Termux ports

[claude-code](https://github.com/Thr45hx/claude-code-termux-native) ·
[grok (1.x)](https://github.com/Thr45hx/grok-cli-termux-native) ·
[antigravity](https://github.com/Thr45hx/antigravity-cli-termux-native) ·
[opencode](https://github.com/Thr45hx/opencode-termux-native) ·
[copilot](https://github.com/Thr45hx/copilot-cli-termux-native) ·
[colab](https://github.com/Thr45hx/colab-cli-termux-native)

---

Unofficial, not affiliated with xAI or Cursor. No Grok program is stored here, the installer downloads it from xAI. Built with AI help. [MIT](LICENSE), as is, no warranty.
