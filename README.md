# TouchCapture

**English** · [한국어](README.ko.md)

A tiny screenshot tool for macOS, in the spirit of the Windows Snipping Tool.
Press **⌘⇧2**, drag a region, mark it up with a pen, and it is already on your clipboard — just paste.

![TouchCapture editor](docs/screenshot.png)

## Features

- **One shortcut**: ⌘⇧2 from anywhere (lives in the menu bar, no Dock icon)
- **Region or window**: drag a region, or press Space to pick a single window
- **Mark-up tools**: pen, highlighter, rectangle, arrow — 6 colors, 3 widths
- **Auto copy**: every stroke updates the clipboard (PNG + TIFF), so ⌘V works right away
- **One editor window**: a new capture replaces the previous one
- **Save as PNG** when you need a file
- **Launch at login** (optional, from the menu bar icon)

Still images only — no screen recording.

## Requirements

- macOS 15 or later
- To build: Xcode **Command Line Tools** (full Xcode is not needed) — `xcode-select --install`

## Install

### Download (easiest)

1. Download `TouchCapture-x.y.z-macOS-arm64.zip` from [Releases](https://github.com/yangjipsa/TouchCapture/releases/latest) and unzip it.
2. Move `TouchCapture.app` to your **Applications** folder.
3. The app is not notarized by Apple, so run this once in Terminal before opening it:

```sh
xattr -dr com.apple.quarantine /Applications/TouchCapture.app
```

The download is for Apple silicon Macs (M1 or later). On an Intel Mac, build from source.

### Build from source

```sh
git clone https://github.com/yangjipsa/TouchCapture.git
cd TouchCapture
./scripts/build_app.sh --install     # builds and copies to /Applications
open /Applications/TouchCapture.app
```

### First run: allow screen recording

macOS asks for permission the first time. Open
**System Settings → Privacy & Security → Screen & System Audio Recording**, turn on **TouchCapture**,
then quit and reopen it from the menu bar icon. Without this permission only the desktop wallpaper is captured.

### Copying the app to another Mac

You can copy `build/TouchCapture.app` to another Mac (Apple silicon, macOS 15+).
The app is ad-hoc signed, so if macOS says it is damaged or from an unidentified developer, run once:

```sh
xattr -dr com.apple.quarantine /Applications/TouchCapture.app
```

## How to use

1. Press **⌘⇧2** and drag over the area to capture. (Space: pick a window · Esc: cancel)
2. Draw on it in the editor window.
3. Paste anywhere with **⌘V** — the marked-up image is already copied.
4. Press **⌘S** to save a PNG, **Esc** to close.

| Key | Action |
|---|---|
| ⌘⇧2 | Capture a region (works from any app) |
| 1 · 2 · 3 · 4 | Pen · Highlighter · Rectangle · Arrow |
| ⇧ while drawing | Straight horizontal/vertical line (pen, highlighter) |
| ⌘Z / ⌘⇧Z | Undo / Redo |
| ⌘C | Copy again |
| ⌘S | Save as PNG |
| Esc / ⌘W | Close the editor |

Menu bar icon (scissors): **Capture region**, **Launch at login**, **Quit**.

## Troubleshooting

| Problem | Fix |
|---|---|
| Only the wallpaper is captured | Allow Screen Recording (see above) and restart the app |
| ⌘⇧2 does nothing | Another app may already use ⌘⇧2 — quit it, or use the menu bar icon |
| "Launch at login" fails | The app must be in `/Applications` |

## Build & test

```sh
./scripts/build_app.sh                                     # → build/TouchCapture.app
build/TouchCapture.app/Contents/MacOS/TouchCapture --selftest
```

Built with Swift + AppKit as a Swift Package. The global hotkey uses Carbon `RegisterEventHotKey`
(no Accessibility permission needed); capture uses the system `screencapture -i`.

## License

[MIT](LICENSE)
