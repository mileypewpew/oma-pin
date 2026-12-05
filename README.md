# oma-pin — Omarchy Privacy INdicators

Bar widgets for the [Omarchy](https://omarchy.org) shell that show, clearly and
on-screen, when your **camera** or **microphone** is actually in use — the kind
of privacy indicators Windows, macOS and GNOME have, which the Linux desktop
otherwise leaves to a brief hardware LED (camera) or nothing at all (mic).

Each widget lights up only on *real capture*, not on the many ways apps touch a
device without using it (enumeration, metadata subscriptions, format probing).

## Plugins

| Plugin | Status | What it does |
| --- | --- | --- |
| [`miley.camguard`](miley.camguard/) | ✅ working | Lights the bar while the webcam is being captured from. |
| `miley.micguard` | 🚧 planned | Same idea for the microphone (active recording stream). |

Camera and microphone detection work differently (video is a held `/dev/video*`
capture node; audio is an active PipeWire recording stream), so each is its own
self-contained plugin. See each plugin's own README for details.

## Install

Clone the repo somewhere, then copy the plugin(s) you want into Omarchy's
plugins directory (Omarchy rejects a plugin folder that is a symlink, so copy
rather than link):

```bash
git clone https://github.com/mileypewpew/oma-pin ~/Projects/oma-pin
cp -r ~/Projects/oma-pin/miley.camguard ~/.config/omarchy/plugins/miley.camguard

omarchy plugin validate ~/.config/omarchy/plugins/miley.camguard
omarchy bar put miley.camguard --section right
omarchy-restart-shell   # required: the shell does not hot-reload plugin code
```

To update later: `git pull`, re-copy the folder, then `omarchy-restart-shell`.

## Requirements

- Omarchy shell (Quickshell-based bar)
- `inotify-tools`, `v4l-utils` (for `miley.camguard`)

```bash
sudo pacman -S --needed inotify-tools v4l-utils
```

## Development note

Omarchy runs the shell with the Quickshell file-watcher disabled, so editing a
plugin does **not** hot-reload it. Run `omarchy-restart-shell` to load code
changes onto the live bar. `omarchy agent look plugin <dir>` compiles current
code in a separate process, so it can show correct behaviour while the live bar
still runs stale code — don't trust it as proof the bar updated.

## License

MIT — see [LICENSE](LICENSE). Applies to all plugins in this repository.
