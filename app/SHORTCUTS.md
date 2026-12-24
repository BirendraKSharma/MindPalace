# MindPalace — Keyboard Shortcuts

No toolbars. Everything is a key.

## Global (anywhere on the system)

| Key | Action |
|---|---|
| `Ctrl+Shift+Space` | Show / hide MindPalace (fallback: `Alt+Space`) |
| your togglefloating key | Hyprland only: MindPalace tiles/floats like any other window (the installer binds nothing extra) |

Both are what the installers set up by default — pick different keys during
install, or change them later in `config.json` next to `palace.json`
(`hotkey`, `fallbackHotkey`; on Hyprland edit `~/.config/hypr/mindpalace.{lua,conf}`).

## App

| Key | Action |
|---|---|
| `Esc` | Hide to tray (saves first) |
| `Ctrl+N` | New note |
| `Ctrl+S` | Save now (autosave runs anyway, 0.7s after you stop typing) |
| `Ctrl+V` with an image on the clipboard | Save the image into the vault (works anywhere in the window) |
| Drag & drop any file onto the window | Copy it into the vault as a file item |
| `Ctrl+K` | Jump to search |

## Search (while the search box is focused)

Fuzzy matching: characters just need to appear in order — `hspmaster` finds "hospital-master",
`bcklg excl` finds the Backlog Excel note. Multiple words must all match (any field).

| Key | Action |
|---|---|
| `↑` / `↓` | Move through results |
| `Enter` | Open the selected item in the pad |
| `Ctrl+Enter` | **Grab**: copy the item (text → text, image → image, file → its path) and hide the window |
| `Esc` | Clear the search (press again to hide the window) |

Hovering a list item shows `pin` / `arc` (archive) / `del` — archived items live under
the `arc` filter and can be restored. `del` removes the item for good (click it twice:
it asks `sure?` first); for images and files the copy in the vault folder stays on disk.

## Editor — writing

| Key | Action |
|---|---|
| `(` `[` `{` `'` `"` `` ` `` | Auto-close the pair (VS Code style): wraps a selection, typing the closing char skips over it, `Backspace` deletes an empty pair |
| `Ctrl+Z` / `Ctrl+Y` | Undo / redo |
| `Ctrl+F` | Find in note (then `Enter` / `Shift+Enter` next/previous, `Esc` closes) |
| `Tab` / `Shift+Tab` | Indent / outdent line or selection |
| `Enter` in a list | Continue the markdown list |

## Editor — VS Code-style editing

| Key | Action |
|---|---|
| `Alt+Click` | Add another cursor (multi-cursor) |
| `Alt+Drag` | Column (rectangular) selection |
| `Ctrl+D` | Select next occurrence of current selection (repeat to add more cursors) |
| `Ctrl+A` | Select all |
| `Ctrl+Shift+K` | Delete line |
| `Alt+↑` / `Alt+↓` | Move line up / down |
| `Shift+Alt+↑` / `Shift+Alt+↓` | Copy line up / down |
| `Alt+L` | Select line (repeat to extend) |
| `Ctrl+[` / `Ctrl+]` | Outdent / indent line |
| `Ctrl+Enter` | Insert blank line below |
| `Ctrl+←` / `Ctrl+→` | Move by word |
| `Ctrl+Backspace` / `Ctrl+Delete` | Delete word left / right |
| `Home` / `End` | Smart line start / end |
| `Esc` (with multiple cursors) | Back to a single cursor |

## Inline commands (type at the end of a line, press Enter)

| You type | What happens |
|---|---|
| `23 * 56 --calc` | The line becomes `23 * 56 = 1288`. Supports `+ - * / % ^ ( )`, decimals, `1,234` separators, `×`/`x`/`÷`. `%` is modulo. If the text isn't pure arithmetic, Enter just inserts a newline. |
| `tauri window rules --search` | Opens your browser with a web search for the text; the `--search` suffix is removed from the line. Engine: Google, or set `searchUrl` in `config.json` (e.g. `"https://duckduckgo.com/?q="`). |
| `こんにちは --translate` | **AI, only while connected**: translates the line (auto Japanese↔English), result appears on the next line. |
| `some rough text --rephrase` | **AI, only while connected**: rephrases the line to be clearer, same language. |
| `some rough text --retra` | **AI, only while connected**: rephrase **and** translate in one go — the next two lines become the rephrased text, then its translation (auto Japanese↔English). |
| `明日は東京で会議があります --hiragana` | **AI, only while connected**: rewrites the line in hiragana and katakana only — no kanji — with spaces between phrases: `あしたは とうきょうで かいぎが あります`. Katakana stays for loanwords and foreign names. An English line is translated to Japanese first. |
| `anything --yourskill` | Any `## yourskill` section you add to `SKILLS.md` (next to palace.json) becomes a command — no code needed. |
| `--translate` **alone on its own line** (any AI command) | Runs on **everything above it** — several lines and paragraphs, blank lines included — instead of one line. The command line is replaced by the result, which keeps the same line breaks. |

Calc and search work offline, cursor can be anywhere on the line.

### One line, or everything above

Every AI command has two forms:

```
first paragraph, written as usual

second paragraph after a blank line
--translate
```

- **Text and command on the same line** (`some text --translate`): only that
  line is used. A blank line above it cuts off everything before.
- **Command alone on its own line**: everything above it in the note is used,
  blank lines included.

To stop it from reaching older text, put a divider line — three hyphens,
`---`, on a line of their own (leave a blank line before it) — above the part
you want. The command then reads only what is between the divider and itself:

```
older text, already translated — left alone

---

new paragraph one

new paragraph two
--rephrase
```

A command alone on a line with nothing above it does nothing (Enter just adds
a line). One command takes at most 6000 characters; longer text gets a
`text too long` note instead — add a `---` line to split it.

**AI is off by default and never chosen for you** — click the star button in
the titlebar and it lists every AI CLI found on the machine (`claude`, `codex`,
`opencode`, `ollama`; ollama is the fully-offline option, set `"aiModel"` in
config.json); pick one, or `not now`. Click the star again to disconnect, and
once more to pick a different one. While disconnected,
`--skill` lines are plain text and nothing is ever sent anywhere. While
connected, only the text you run a command on is sent: that one line, or —
for a command alone on its own line — the text above it up to the nearest
`---` divider. Nothing else in the palace ever is.

## Markdown (typed, styled live — no toolbar)

| Syntax | Result |
|---|---|
| `# text` → `### text` | Headings (sized in the editor) |
| `**bold**`, `*italic*`, `~~strike~~` | Inline emphasis |
| `` `code` `` | Inline code |
| `- item`, `1. item` | Lists |
| `> quote` | Quote |
| `[label](url)` | Link |
