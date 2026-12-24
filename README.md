# MindPalace

An always-on-top glass scratchpad for notes, images and files — global hotkey,
tray, fuzzy search, inline `--commands`, optional AI.

**Just want to install it?** Take a zip from `dist/`, extract it, and run the
installer inside (each zip has its own README):

| Zip | For |
|---|---|
| `dist/MindPalace-windows.zip` | Windows — `install.ps1`, installs in seconds |
| `dist/MindPalace-linux.zip` | Linux / Omarchy — `install.sh` builds on the machine; `uninstall.sh` removes it completely |
| `dist/MindPalace-source.zip` | Developers — this source tree, without personal data |

The rest of this file is for building from source: MindPalace is a Tauri 2
app, a React/TypeScript frontend inside a tiny Rust shell. It takes you from
a fresh machine to your own build — change anything you like and ship your
own version.

## Prerequisites

**All platforms**

- **Rust** — install via [rustup](https://rustup.rs) (stable toolchain).
- **Node.js 20+** — [nodejs.org](https://nodejs.org) or your package manager.

**Windows**

- Visual Studio **Build Tools** with the "Desktop development with C++"
  workload (the Rust MSVC toolchain needs its linker).
- WebView2 runtime — preinstalled on Windows 10/11.

**Linux** (Tauri needs the WebKitGTK stack)

```bash
# Arch / Omarchy
sudo pacman -S --needed webkit2gtk-4.1 base-devel curl wget file openssl appmenu-gtk-module libappindicator-gtk3 librsvg xdotool
```

```bash
# Debian / Ubuntu
sudo apt install libwebkit2gtk-4.1-dev build-essential curl wget file libxdo-dev libssl-dev libayatana-appindicator3-dev librsvg2-dev
```

```bash
# Fedora
sudo dnf install webkit2gtk4.1-devel openssl-devel curl wget file libappindicator-gtk3-devel librsvg2-devel libxdo-devel
```

## Run and build

```bash
cd app
npm install
npm run tauri dev     # development run (the first Rust build takes a while)
npm run tauri build   # release build
```

Release artifacts land under `app/src-tauri/target/release/`:
the bare executable, plus an NSIS installer on Windows
(`bundle/nsis/*-setup.exe`) or .deb/.rpm/AppImage on Linux.

In dev runs the palace data lives in `agent/data/` (created on first save);
installed builds read the `MINDPALACE_DATA` location — see `app/README.md`.

## Repository map

| Path | What it is |
|---|---|
| `app/src/` | React frontend — `App.tsx` (shell, titlebar, sidebar), `Editor.tsx` (CodeMirror pad), `commands.ts` (inline `--command` parsing, offline calculator) |
| `app/src-tauri/src/lib.rs` | The entire Rust side: window/tray/hotkey, storage, vault, `--search`, the AI bridge |
| `app/src-tauri/tauri.conf.json` | Window flags (frameless, transparent, always-on-top), bundle + icons |
| `agent/data/` | Your palace when running from the repo (`palace.json`, `vault/`, `config.json`, `SKILLS.md`) — personal data, never part of the source zip |
| `installer-templates/` | **Templates only** — `install.ps1`, `install.sh`, `install-offline.sh`, `uninstall.sh` (Linux, used as-is) and per-OS READMEs with no app inside. The packaging scripts turn them into the real installers; don't run them to install |
| `scripts/` | `package.ps1` builds the three shipping zips; `package-linux-offline.sh` builds the offline Linux zip |
| `dist/` | The finished zips, nothing else — the only place to install from |
| `.claude/skills/mindpalace` | Claude Code skill that organizes/searches the palace |

Docs worth reading before you customize: `app/README.md` (data locations,
platform behavior), `app/SHORTCUTS.md` (every key and inline command),
`app/LINUX.md` (Hyprland/Omarchy specifics).

## Where to customize

- **Inline commands**: offline ones (like `--calc`) live in
  `app/src/commands.ts` + the Enter handler in `Editor.tsx`; `--search` is in
  `lib.rs` (`web_search`). AI commands need **no code at all** — every
  `## name` section in `SKILLS.md` (next to palace.json, created on first AI
  connect) becomes a `--name` command. `--translate`, `--rephrase`,
  `--retra` (rephrase, then translate) and `--hiragana` (kana-only, spaced)
  ship as defaults in `DEFAULT_SKILLS`. `text --name` sends that line;
  `--name` alone on its own line sends everything above it back to a `---`
  divider or the top of the note (`blockAbove` in `commands.ts`; the size
  cap is `MAX_AI_CHARS` in `lib.rs`). Nothing else is ever sent.
- **AI backends**: `lib.rs` (`AI_BACKENDS`, and the argv built in `ai_run`) —
  presets for claude / codex / opencode / ollama, or set `"ai": "custom"`
  with an `"aiCommand"` argv template in config.json. AI is **off by
  default** and **never chosen for the user**: the star button lists every
  CLI that `ai_status` finds and the user picks one (the picker is in
  `App.tsx`); the installers offer the same choice with skip as the default.
  While off, the app never spawns any AI process.
- **Sidebar actions**: `pin` / `arc` / `del` on hover live in `App.tsx`
  (`togglePin`, `toggleArchive`, `deleteItem` — delete asks `sure?` first).
- **Look**: all colors are CSS variables at the top of `app/src/App.css`,
  with dark as the default and a light block under
  `@media (prefers-color-scheme: light)` — the app follows the OS theme
  (`"theme": "dark" | "light"` in config.json forces one).
- **config.json keys** (next to palace.json): `hotkey`, `fallbackHotkey`,
  `window {width,height}`, `autostart`, `searchUrl`, `theme`,
  `ai`, `aiModel`, `aiCommand`.

## Packaging installers (optional)

`scripts/package.ps1` (Windows PowerShell) builds the zips in `dist/` from
the templates in `installer-templates/`:

- `MindPalace-windows.zip` — README + `install.ps1` with the NSIS setup exe
  embedded (base64 in a trailing block comment).
- `MindPalace-linux.zip` — README + `install.sh` with a source tarball
  embedded; it builds on the target machine and wires up the desktop
  (Hyprland rules, autostart). `uninstall.sh` ships beside it and is the
  single place that knows what an install leaves behind (binary, desktop and
  autostart entries, Hyprland hook, web-view data) — add to it whenever an
  installer starts writing something new.
- `MindPalace-source.zip` — this source tree, for developers.

`scripts/package-linux-offline.sh` (run **on Linux**) builds a fourth one:
`dist/MindPalace-linux-offline.zip` — a prebuilt AppImage wrapped in a
self-extracting installer that needs **no internet, Rust or Node** on the
target machine and installs in seconds (~100 MB instead of 2 MB). The same
`uninstall.sh` ships in it.

On Linux you don't need the packager: `npm run tauri build` already gives
you .deb / .rpm / AppImage, or run `installer-templates/install.sh` from the
repo (with no payload it builds from the checkout it sits in).

## License / sharing

Personal project — if you fork it, strip `agent/data/` (your palace is
private data) before sharing anything.
