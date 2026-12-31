# block-claude

Redirect **`s-cdn.anthropic.com`** to your own Mac using `/etc/hosts`. This is the hostname used to load Sift's device-fingerprinting script and send reports in the Claude sessions examined below. Claude's website and API keep their normal addresses.

One shell script, no subscription or background service. The change applies to all users of the Mac and survives restarts.

## Quick start

Use Terminal on macOS. Review the [script](block-claude) before granting administrator access.

```sh
git clone https://github.com/tmanish/block-claude.git
cd block-claude
less block-claude
```

Press `q` to exit the viewer, then run the following command.

```sh
./block-claude block
```

Quit your browser and Claude Desktop completely with **⌘Q**, then reopen them to drop cached connections. Run `./block-claude check` to verify the local override.

| Command | Effect |
| --- | --- |
| `./block-claude block` | Install both mappings or repair a missing one. Repeating it leaves a complete block unchanged. |
| `./block-claude check` | Read both entries and check the macOS resolver. Returns zero only when both loopback addresses are present and no other address appears. |
| `./block-claude undo` | Remove only the exact lines added by this tool. Quit and reopen affected apps again. |

Prefer Finder? Download the [ZIP](https://github.com/tmanish/block-claude/archive/refs/heads/main.zip), extract it, and open **Claude-CDN.command**. Keep it next to **block-claude**. The menu offers the same three actions. If the launcher lacks execute permission, review the files and run `sh ./block-claude block` in the extracted folder.

Only changes require `sudo`. Run the script as your usual user. It asks for your Mac administrator password when needed. **Run `undo` before deleting the folder** if you want to remove the override.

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

The script backs up `/etc/hosts` to `/etc/hosts.before-claude-cdn-XXXXXXXX` with a unique suffix and stages the change beside the original. It checks that the original still matches the backup before replacing it, then refreshes macOS name caches. Backups stay on the Mac. The script manages these two entries.

```text
127.0.0.1 s-cdn.anthropic.com # local-claude-cdn-block
::1 s-cdn.anthropic.com # local-claude-cdn-block
```

An existing, independently configured mapping stops installation. Review it before proceeding. To inspect what macOS returns yourself, run `dscacheutil -q host -a name s-cdn.anthropic.com`. If verification fails after a change, inspect the output and retry `check`. The file may already have changed, so `undo` remains available.

## Limitations

- **One hostname only.** Other telemetry, alternate endpoints and previously downloaded scripts remain possible. This tool leaves cookies, caches and existing server records untouched.
- **Local resolution only.** A proxy resolving names remotely, a custom resolver or a direct IP connection can bypass the override. A local service listening on a loopback address could receive redirected connections.
- **Desktop compatibility.** The inspected Desktop build uses [Electron](https://www.electronjs.org/docs/latest/api/session), whose resolver supports hosts files. We verified macOS resolution and did not launch Desktop again after applying this override. The script cannot verify every app's network behavior.
- **Compatibility can change.** Sign-in or other features may break. Run `undo` to troubleshoot. A system update or device management policy can replace the hosts file. Recheck after such changes.

## Development

Run `make test` on macOS. The tests use disposable files and simulated resolver responses. They exercise install, repair, repeat runs, conflicting entries, failed replacement and undo without administrator access. GitHub Actions runs the same suite on macOS.

When reporting an issue, include your macOS version and the command that failed. Redact account identifiers, request parameters and unrelated hosts entries.

## License

[MIT](LICENSE). Independent project, unaffiliated with Anthropic or Sift.
