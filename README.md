# block-claude

Redirect **`s-cdn.anthropic.com`** to your own computer on **macOS, Windows, or Linux** using the system hosts file. This is the hostname used to load Sift's device-fingerprinting script and send reports in the Claude sessions examined below. Claude's website and API keep their normal addresses.

The override applies to every user on the computer and survives restarts. No subscription, browser extension, or background service is required.

## Quick start

[Download and extract the ZIP](https://github.com/tmanish/block-claude/archive/refs/heads/main.zip) or clone the repository. Run the commands from the extracted folder or checkout.

```sh
git clone https://github.com/tmanish/block-claude.git
cd block-claude
```

Review the [shell script](block-claude) or [PowerShell script](block-claude.ps1) before granting administrator access. Choose the command for the action you want.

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

Use a GNU/Linux host with standard GNU tools, Python 3 for the resolver check, and `sudo` for changes as a regular user. The script also works as root. Use `sh ./block-claude block` if needed. Containers and systems with a bind-mounted or automatically generated `/etc/hosts` may reject or overwrite changes.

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

## Development

Run `make test` on macOS or GNU/Linux and `.\tests\test.ps1` in PowerShell on Windows. [GitHub Actions](https://github.com/tmanish/block-claude/actions/workflows/test.yml) tests macOS, Ubuntu, Windows PowerShell 5.1, and PowerShell 7. Tests use disposable hosts files and simulated resolver responses without administrator access. They cover install, repair, repeat runs, conflicts, and undo. Live application traffic was examined only on macOS.

When reporting an issue, include your operating system and version and the command that failed. Redact account identifiers, request parameters and unrelated hosts entries.

## License

[MIT](LICENSE). Independent project, unaffiliated with Anthropic or Sift.
