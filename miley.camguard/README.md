# Camera Guard

A bar widget for the [Omarchy](https://omarchy.org) shell that lights up whenever
a program is actually capturing from your webcam — so a silent capture can't go
unnoticed.

- **Hollow camera icon** when idle.
- **Filled red icon, gently pulsing** while the camera is in use.
- Stays lit for a few seconds after the camera is released, so even a very short
  grab (e.g. a half-second snapshot) is visible rather than a flash you'd miss.

It is a software complement to the hardware activity LED: the LED is only lit
while the sensor streams, so a brief capture is an easily-missed blink, and it
tells you nothing about *what* has the camera. This widget gives a clear,
lingering, on-screen signal.

## Why it isn't fooled by Discord, browsers, etc.

Getting this right took some care, because several common apps touch the camera
without capturing video:

- **Device enumeration.** Browsers and chat apps repeatedly open and close the
  camera (often ~10×/second) just to list devices. Each open lasts well under a
  millisecond.
- **Metadata subscriptions.** A UVC webcam exposes extra *metadata* nodes
  (e.g. `/dev/video1`, `/dev/video3`) alongside the real *capture* nodes
  (`/dev/video0`, `/dev/video2`). Apps such as Discord hold a metadata node open
  continuously as a device subscription — without ever capturing a frame.

Camera Guard handles both:

1. It watches **only true capture nodes** (those whose V4L2 Device Caps advertise
   `Video Capture`), ignoring metadata nodes and virtual `v4l2loopback` devices.
2. It decides "in use" from the **ground truth** — scanning `/proc` for a process
   that actually *holds a capture node open* — rather than from open/close event
   counts, which are unreliable (fd duplication, format probing and interleaved
   enumeration make them badly unbalanced). A real capture holds the device
   continuously; sub-millisecond enumeration opens are never caught by the scan.

inotify events on the capture nodes are used only to *wake* the check, so an idle
machine does no work.

## Requirements

- Omarchy shell (Quickshell-based bar)
- [`inotify-tools`](https://archlinux.org/packages/extra/x86_64/inotify-tools/)
  (`inotifywait`)
- [`v4l-utils`](https://archlinux.org/packages/extra/x86_64/v4l-utils/)
  (`v4l2-ctl`) — used to identify capture vs. metadata nodes. If it is missing,
  the widget falls back to watching all real (non-virtual) video nodes.

```bash
sudo pacman -S --needed inotify-tools v4l-utils
```

## Install

This plugin lives in the [oma-pin](../) monorepo. Clone it and copy this folder
into Omarchy's plugins directory (Omarchy rejects a plugin folder that is a
symlink, so copy rather than link):

```bash
git clone https://github.com/mileypewpew/oma-pin ~/Projects/oma-pin
cp -r ~/Projects/oma-pin/miley.camguard ~/.config/omarchy/plugins/miley.camguard
omarchy plugin validate ~/.config/omarchy/plugins/miley.camguard
omarchy bar put miley.camguard --section right
omarchy-restart-shell   # required: the shell does not hot-reload plugin code
```

To preview the widget without touching the running bar:

```bash
omarchy agent look plugin ~/.config/omarchy/plugins/miley.camguard
omarchy agent look plugin ~/.config/omarchy/plugins/miley.camguard --set inUse=true
```

## The helper

`bin/camwatch` is a small, dependency-light shell script:

- `camwatch nodes` — print the capture nodes being watched.
- `camwatch monitor` — stream `OPEN`/`CLOSE` tokens from the capture nodes (used
  to wake the widget).
- `camwatch count` — print how many processes currently hold a capture node open
  (the ground-truth check).

## Tuning

Properties at the top of `BarWidget.qml`:

- `pollMs` (default 400) — how often the holder check runs while the camera
  subsystem is active. Lower = faster/finer detection, more CPU.
- `lingerMs` (default 4000) — how long the alert stays lit after release.
- `confirmMs` / `activityMs` — detection and activity-window timing.

## A note on cost

While something keeps the camera subsystem busy (e.g. Discord enumerating in the
background), the widget scans `/proc` a few times per second — a few percent of
one CPU core. When nothing is touching the camera, it is fully idle. A compiled
helper could cut the scan cost substantially if that background load matters to
you.

## License

MIT — see [LICENSE](LICENSE).
