![A bulldog in a police uniform stops a masked thief from pulling a fingerprint off a laptop screen.](assets/block-claude-graphic.png)

# 🚫 block-claude

[![Latest release](https://img.shields.io/github/v/release/tmanish/block-claude?label=release&color=0969da)](https://github.com/tmanish/block-claude/releases/latest)
[![Total release downloads](https://img.shields.io/github/downloads/tmanish/block-claude/total?color=007d75)](https://github.com/tmanish/block-claude/releases)
[![Supported platforms: macOS, Windows, Linux](https://img.shields.io/badge/platforms-macOS%20%7C%20Windows%20%7C%20Linux-57606a)](#quick-start)
[![MIT license](https://img.shields.io/github/license/tmanish/block-claude?color=8250df)](LICENSE)

**block-claude redirects requests to `s-cdn.anthropic.com` back to your own computer.** Claude Desktop and Claude in a browser use this hostname to load Sift’s device-fingerprinting script and send reports.

**What we found.** On one Mac, we found five Claude Desktop requests with **78 parameters each**, including an identifier that matched the user’s Claude account UUID. After we moved the desktop app to the Trash, Chrome still tried to contact the same hostname during sign-in. **Claude continued to work normally in our browser tests when we blocked it.** [See the test results](#what-we-observed).

**How the script works.** It adds two entries to the system hosts file on **macOS, Windows, and Linux**. These map `s-cdn.anthropic.com` to `127.0.0.1` and `::1`, the IPv4 and IPv6 addresses for your own computer. When an app uses those entries, its connection stays on your device. On our test Mac, both connections were refused locally.

- The block applies to all users, survives restarts, and can be undone with one command.
- The script is free and open source. It requires no subscription, extra firewall, or background service.
- The script collects no telemetry.

> **Scope:** This blocks one hostname for apps that use standard system name resolution. Other Claude telemetry and device fingerprinting may still occur. [See limitations](#limitations).

## Download [v1.0.0](https://github.com/tmanish/block-claude/releases/tag/v1.0.0)

Choose your platform, extract the archive, and open a terminal in the extracted folder. Each package includes the script, this guide, and the MIT license. The macOS package also includes a Finder launcher.

| Platform | Download | Requirements |
| --- | --- | --- |
| macOS | [macOS ZIP](https://github.com/tmanish/block-claude/releases/download/v1.0.0/block-claude-v1.0.0-macos.zip) | Built-in tools |
| Windows | [Windows ZIP](https://github.com/tmanish/block-claude/releases/download/v1.0.0/block-claude-v1.0.0-windows.zip) | Windows PowerShell 5.1 or PowerShell 7 |
| GNU/Linux | [Linux tar.gz](https://github.com/tmanish/block-claude/releases/download/v1.0.0/block-claude-v1.0.0-linux.tar.gz) | GNU tools and Python 3 |

For the script alone, download the [macOS and Linux shell script](https://github.com/tmanish/block-claude/releases/download/v1.0.0/block-claude.sh) or the [Windows PowerShell script](https://github.com/tmanish/block-claude/releases/download/v1.0.0/block-claude.ps1). [SHA-256 checksums](https://github.com/tmanish/block-claude/releases/download/v1.0.0/SHA256SUMS) cover all five downloads.

## Quick start

Review the [shell source](https://github.com/tmanish/block-claude/blob/v1.0.0/block-claude) or [PowerShell source](https://github.com/tmanish/block-claude/blob/v1.0.0/block-claude.ps1) before granting administrator access. The commands below use the files in the platform packages. For the standalone shell download, replace `./block-claude` with `sh ./block-claude.sh`.

| Action | macOS and GNU/Linux | Windows PowerShell |
| --- | --- | --- |
| Install or repair | `./block-claude block` | `.\block-claude.ps1 block` |
| Verify without changing anything | `./block-claude check` | `.\block-claude.ps1 check` |
| Remove the managed entries | `./block-claude undo` | `.\block-claude.ps1 undo` |

After installing or undoing, fully quit and reopen affected apps to drop cached connections. Repeating `block` leaves a complete override unchanged. To remove it, run `undo` before deleting the folder. Deleting the scripts alone leaves the block in place.

### macOS

Use Terminal or double-click **Claude-CDN.command** in Finder for an interactive menu. Keep the launcher next to **block-claude**. The script uses built-in tools and requests `sudo` only for changes. If the ZIP lost execute permissions, run `sh ./block-claude block`.

### Windows

Use native Windows PowerShell 5.1 or PowerShell 7 on Windows. Open PowerShell **as Administrator** for changes, then navigate to the project folder. A normal session can run `check`. If your execution policy prevents running scripts, follow your organization's policy. Running the Linux script inside WSL affects the Linux environment only.

### Linux

Use a GNU/Linux host with standard GNU tools, Python 3 for the resolver check, and `sudo` for changes as a regular user. The script also works as root. If the script lacks execute permission, use `sh ./block-claude block`. Containers and systems with a bind-mounted or automatically generated `/etc/hosts` may reject or overwrite changes.

## What we observed

[Anthropic lists Sift](https://trust.anthropic.com/subprocessors) as a provider for fraud and abuse detection. Device fingerprinting combines browser and hardware signals, such as screen dimensions, time zone and graphics rendering, to help recognize a device. [Kaamel's macOS audit](https://www.kaamel.com/blog/en-claude-desktop-privacy-audit) documented the Sift script running before sign-in and account identifiers in some signed-in sessions. [Sulat's analysis](https://news.sulat.com/2026/12/30/claude-desktop-sift/) distinguishes Sift from the separate Umber Finch device check.

On one Mac in December 2026, we compared cached HTTP responses with Little Snitch connection logs.

| Source | Observation |
| --- | --- |
| Claude Desktop 20.10192.0 and 20.10192.1 | The cache contained five requests to this hostname with 78 parameters each, HTTP 200 responses and a 1×1 GIF. Each request included an identifier matching the locally stored Claude account UUID. |
| Chrome | The cache contained four similar requests associated with `claude.ai` and `claude.com`. These lacked the explicit account identifier field seen in the desktop requests. |
| Sign-in after moving Desktop to Trash | Little Snitch attributed repeated connection attempts to Chrome. After a firewall rule denied the hostname, Chrome retried and the site remained usable in this test. |
| Local hosts override | macOS returned only `127.0.0.1` and `::1`. Both local addresses refused TCP connections on port 443 during the check. |

The browser can reach this endpoint independently of Desktop. We found no evidence of Desktop continuing to run after removal or of individual targeting. The cache is incomplete. A [connection log](https://help.obdev.at/littlesnitch7/monitor-log) shows attempts and denials, but cannot tell us how many fingerprint reports succeeded or what a server retained or forwarded. We have omitted raw request URLs, account IDs and screenshots for privacy.

## How it works

The utility stages changes beside the system hosts file, checks for concurrent edits, and saves a local backup named `hosts.before-claude-cdn-*` on each change. It manages only these two lines in `/etc/hosts` on macOS and [Linux](https://www.man7.org/linux/man-pages/man5/hosts.5.html), or `%SystemRoot%\System32\drivers\etc\hosts` on Windows.

```text
127.0.0.1 s-cdn.anthropic.com # local-claude-cdn-block
::1 s-cdn.anthropic.com # local-claude-cdn-block
```

If another entry already maps the hostname, installation stops. Review the conflict before proceeding. Undo preserves any untagged mappings.

The utility flushes macOS caches, uses [`ipconfig /flushdns`](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/ipconfig) on Windows, and requests a cache flush on Linux when it detects a supported systemd-resolved service.

`check` requires both tagged entries and both loopback addresses from the system resolver, with no other addresses. It can report an unverified result on a system with IPv6 disabled or stale caches. The file may already have changed if verification fails. Retry `check` or run `undo` to revert.

## Limitations

- **One hostname only.** Other telemetry, alternate endpoints and previously downloaded scripts remain possible. This tool leaves cookies, caches and existing server records untouched.
- **Local resolution only.** A proxy resolving names remotely, a custom resolver or a direct IP connection can bypass the override. A local service listening on a loopback address could receive redirected connections.
- **Desktop compatibility.** The inspected Desktop build uses [Electron](https://www.electronjs.org/docs/latest/api/session), whose resolver supports hosts files. We verified macOS resolution and did not launch Desktop again after applying this override. The script cannot verify every app's network behavior.
- **Compatibility can change.** Sign-in or other features may break. Run `undo` to troubleshoot. A system update or device management policy can replace the hosts file. Recheck after such changes.

## Local testing

Clone the repository to get the test suite. The release packages contain the utilities and documentation only.

```sh
git clone https://github.com/tmanish/block-claude.git
cd block-claude
```

Run the command for your platform from the repository root. The tests use temporary hosts files and simulated resolver responses. They leave your system hosts file untouched and require no administrator access.

| Platform | Command | What it runs |
| --- | --- | --- |
| macOS or GNU/Linux | `make test` | Shell syntax checks and the shell test suite |
| Windows PowerShell 5.1 or PowerShell 7 on Windows | `.\tests\test.ps1` | The PowerShell test suite |

If Make is unavailable, run `sh tests/test.sh` for the shell test suite alone. Both suites cover installation, repeat runs, repair, conflicting mappings, and undo. A successful run exits with code zero.

To verify an installed block on your own computer, use the read-only [`check` command](#quick-start). The local tests do not measure live app traffic. The observations above came from macOS.

When reporting an issue, include your operating system and version and the command that failed. Redact account identifiers, request parameters and unrelated hosts entries.

## License

[MIT](LICENSE). Independent project, unaffiliated with Anthropic or Sift.
