# MindPalace — Linux OFFLINE install

One file, no internet, no compiler: a prebuilt AppImage (with WebKitGTK and
every library bundled) is embedded inside `install.sh`. It installs in
seconds on any Linux machine.

```bash
chmod +x install.sh
./install.sh
```

Variants:

```bash
./install.sh --dry-run
```

```bash
./install.sh --defaults
```

`--dry-run` shows every change without touching anything.

## Uninstall

```bash
bash uninstall.sh
```

`uninstall.sh` sits next to `install.sh` and works on its own — it finds
where things were installed, so it asks only for a yes. It stops the running
app, then removes the launcher, the app folder (`~/.local/lib/mindpalace`),
the app menu entry and icon, every autostart entry (including the one the
app writes itself), the Hyprland file and the one line that loads it, and
the web-view cache and storage (`~/.local/share/com.skumar.mindpalace`,
`~/.cache/com.skumar.mindpalace`). At the end it lists anything still named
MindPalace under `~/.config`, `~/.cache` and `~/.local`.

**Your palace (notes, vault, settings) is kept.** To delete that too:

```bash
bash uninstall.sh --purge
```

It asks you to type `delete` first. Other variants: `--dry-run`, `--yes`,
`--data-dir FOLDER` (palace in a custom place that is no longer recorded).
`./install.sh --uninstall` still works — it runs this same script.

## What it asks

| Prompt | Default |
|---|---|
| Launcher location | `~/.local/bin` |
| App files location | `~/.local/lib/mindpalace` |
| Palace location | `~/.local/share/MindPalace/palace.json` |
| Open/hide hotkey | `Ctrl+Shift+Space` |
| Floating window size | `650x500` |
| Autostart at login | yes |
| Which AI to use | skip (choose later in the app) |
| Hyprland integration | yes (when detected) |

On Hyprland/Omarchy the window floats by default (centered, resizable);
**your own togglefloating key** tiles it like any other window — the
installer binds nothing except the open/hide hotkey.

## How it differs from the normal installer

| | `MindPalace-linux.zip` | this package |
|---|---|---|
| Internet needed | yes (deps, Rust, npm) | **no** |
| Install time | 10–20 min (compiles) | **seconds** |
| Size | ~2 MB | ~80–100 MB |
| Needs Rust/Node | yes | no |

The AppImage is extracted at install time (no FUSE needed, instant app
startup). Hyprland/Omarchy integration, theming, hotkey and autostart are
identical to the normal installer, and reinstalling **merges** into your
existing `config.json` instead of overwriting it.

## Rebuilding this package

On any Linux machine with the build deps (see `README.md` in the source
zip):

```bash
./scripts/package-linux-offline.sh
```

That produces `dist/MindPalace-linux-offline.zip` ready to share.

## After install / troubleshooting

- Settings: `config.json` next to `palace.json` (`hotkey`, `window`,
  `autostart`, `theme`, `searchUrl`, `ai`). The app follows your system
  light/dark theme; `"theme": "dark"` or `"light"` forces one.
- `mindpalace: command not found` → `~/.local/bin` isn't on your PATH.
- AI is optional and off by default — nothing ever leaves the app while
  off. It is never picked for you: skip the installer's AI question and
  the ✦ button will list every AI CLI it finds and ask which to use.
  `ollama` is the fully offline option.
