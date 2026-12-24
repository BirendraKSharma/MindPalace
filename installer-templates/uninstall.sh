#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  MindPalace uninstaller for Linux
#
#  Removes everything either installer put on this machine (the normal
#  install.sh that builds from source, or the offline AppImage one), plus
#  what the app creates by itself while it runs. Needs no installer and no
#  internet. It finds the install locations on its own.
#
#  Your palace (notes, vault, settings) is KEPT unless you pass --purge.
#
#  Flags:
#    --dry-run        show what would be removed, change nothing
#    --yes            no questions
#    --purge          also delete your palace data (you must type "delete")
#    --bin-dir DIR    where the launcher is, if it is not found automatically
#    --app-dir DIR    where the offline app files are, if not found automatically
#    --data-dir DIR   where your palace is, if it is not found automatically
#    --help
# ──────────────────────────────────────────────────────────────────────
set -euo pipefail

DRYRUN=0 YES=0 PURGE=0 BIN_DIR_ARG="" APP_DIR_ARG="" DATA_DIR_ARG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRYRUN=1 ;;
    --yes|--defaults) YES=1 ;;
    --purge) PURGE=1 ;;
    --bin-dir) [ $# -ge 2 ] || { echo "--bin-dir needs a folder" >&2; exit 1; }; BIN_DIR_ARG=$2; shift ;;
    --app-dir) [ $# -ge 2 ] || { echo "--app-dir needs a folder" >&2; exit 1; }; APP_DIR_ARG=$2; shift ;;
    --data-dir) [ $# -ge 2 ] || { echo "--data-dir needs a folder" >&2; exit 1; }; DATA_DIR_ARG=$2; shift ;;
    -h|--help) sed -n '2,20p' "$0" | sed 's/^# \{0,2\}//'; exit 0 ;;
    *) echo "unknown flag: $1 (see --help)" >&2; exit 1 ;;
  esac
  shift
done

bold()  { printf '\033[1m%s\033[0m\n' "$*"; }
note()  { printf '  \033[2m%s\033[0m\n' "$*"; }
warn()  { printf '  \033[33m! %s\033[0m\n' "$*"; }

APP_ID="com.skumar.mindpalace"          # "identifier" in tauri.conf.json
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
HYPR_DIR="$HOME/.config/hypr"
DESKTOP="$HOME/.local/share/applications/mindpalace.desktop"
ICON="$HOME/.local/share/icons/hicolor/128x128/apps/mindpalace.png"

# first line a sed expression prints from a file, or nothing
pick() { { sed -n "$1" "$2" 2>/dev/null || true; } | { head -n 1 || true; }; }

# ── find the install: launcher, offline app folder, palace ───────────
BIN="" APP_DIR="" DATA_FILE=""
if [ -f "$DESKTOP" ]; then
  EXEC_LINE=$(pick 's/^Exec=//p' "$DESKTOP")
  case "$EXEC_LINE" in
    env\ *) # source install: Exec=env "MINDPALACE_DATA=<file>" "<binary>"
      DATA_FILE=$(printf '%s\n' "$EXEC_LINE" | sed -n 's/.*"MINDPALACE_DATA=\([^"]*\)".*/\1/p')
      BIN=$(printf '%s\n' "$EXEC_LINE" | sed -n 's/.*"\([^"]*\)"[[:space:]]*$/\1/p') ;;
    *) BIN=$EXEC_LINE ;;   # offline install: Exec=<launcher>
  esac
fi
if [ -f "$HYPR_DIR/mindpalace.lua" ]; then
  [ -n "$BIN" ] || BIN=$(pick 's/.*exec_cmd("\([^"]*\)").*/\1/p' "$HYPR_DIR/mindpalace.lua")
  [ -n "$DATA_FILE" ] || DATA_FILE=$(pick 's/.*hl\.env("MINDPALACE_DATA",[[:space:]]*"\([^"]*\)").*/\1/p' "$HYPR_DIR/mindpalace.lua")
fi
if [ -f "$HYPR_DIR/mindpalace.conf" ]; then
  [ -n "$BIN" ] || BIN=$(pick 's/^bind = .*, exec, //p' "$HYPR_DIR/mindpalace.conf")
  [ -n "$DATA_FILE" ] || DATA_FILE=$(pick 's/^env = MINDPALACE_DATA,//p' "$HYPR_DIR/mindpalace.conf")
fi
if [ -n "$BIN_DIR_ARG" ]; then BIN="${BIN_DIR_ARG%/}/mindpalace"; fi
if [ -z "$BIN" ]; then BIN=$(command -v mindpalace 2>/dev/null || true); fi
if [ -z "$BIN" ]; then BIN="$HOME/.local/bin/mindpalace"; fi
BIN_DIR=$(dirname "$BIN")

# The offline installer's launcher is a small script naming the app folder.
SOURCE_BUILD=0
if [ -f "$BIN" ]; then
  if grep -q 'MindPalace launcher' "$BIN" 2>/dev/null; then
    TARGET=$(pick 's/^exec "\([^"]*\)".*/\1/p' "$BIN")
    [ -n "$TARGET" ] && APP_DIR=$(dirname "$TARGET")
    [ -n "$DATA_FILE" ] || DATA_FILE=$(pick 's/.*MINDPALACE_DATA:-\(.*\)}"[[:space:]]*$/\1/p' "$BIN")
  else
    SOURCE_BUILD=1
  fi
fi
if [ -n "$APP_DIR_ARG" ]; then APP_DIR=${APP_DIR_ARG%/}; fi
if [ -z "$APP_DIR" ] && [ -d "$HOME/.local/lib/mindpalace" ]; then APP_DIR="$HOME/.local/lib/mindpalace"; fi
if [ -z "$DATA_FILE" ]; then DATA_FILE="${MINDPALACE_DATA:-$DATA_HOME/MindPalace/palace.json}"; fi
DATA_DIR=$(dirname "$DATA_FILE")
if [ -n "$DATA_DIR_ARG" ]; then DATA_DIR=${DATA_DIR_ARG%/}; fi

# Only ever delete a folder that really is the extracted app.
is_app_dir() {
  [ -n "$1" ] && [ -d "$1" ] && [ "$1" != "/" ] && [ "$1" != "$HOME" ] \
    && { [ -e "$1/AppRun" ] || [ -e "$1/MindPalace.AppImage" ]; }
}
if [ -n "$APP_DIR" ] && [ -d "$APP_DIR" ] && ! is_app_dir "$APP_DIR"; then
  warn "$APP_DIR does not look like the MindPalace app folder — leaving it alone"
  APP_DIR=""
fi

bold "MindPalace uninstaller$( [ "$DRYRUN" = 1 ] && printf ' (dry run — nothing is changed)' )"
note "launcher    $BIN$( [ -e "$BIN" ] || printf ' (not there)' )"
if [ -n "$APP_DIR" ]; then note "app files   $APP_DIR"; fi
if [ "$PURGE" = 1 ]; then note "palace      $DATA_DIR  — will be DELETED (--purge)"
else note "palace      $DATA_DIR  — kept"; fi

if [ "$YES" = 0 ] && [ "$DRYRUN" = 0 ]; then
  read -r -p "$(printf '\033[1m?\033[0m Remove MindPalace from this machine [y]: ')" REPLY || REPLY="n"
  REPLY=${REPLY:-y}
  [[ "$REPLY" =~ ^[Yy] ]] || { echo "Nothing was changed."; exit 0; }
fi

REMOVED=0
rm_path() { # rm_path PATH — file, link or folder; never the palace or a parent of it
  local p=$1
  [ -e "$p" ] || [ -L "$p" ] || return 0
  if [ "$p" = "$DATA_DIR" ] || [[ "$DATA_DIR/" == "$p"/* ]]; then
    warn "$p holds your palace — left alone"
    return 0
  fi
  REMOVED=$((REMOVED + 1))
  if [ "$DRYRUN" = 1 ]; then
    printf '  \033[36mwould remove\033[0m %s\n' "$p"
  else
    rm -rf -- "$p"
    printf '  removed %s\n' "$p"
  fi
}

# ── 1. stop the running app (it keeps running after its files are gone) ─
app_pids() {
  local d pid exe a0 a1
  local -a args
  for d in /proc/[0-9]*; do
    pid=${d#/proc/}
    [ "$pid" != "$$" ] && [ -O "$d" ] || continue
    exe=$(readlink "$d/exe" 2>/dev/null || true)
    exe=${exe% (deleted)}
    args=()
    mapfile -d '' -t args < "$d/cmdline" 2>/dev/null || true
    a0=${args[0]:-} a1=${args[1]:-}
    if [ -n "$exe" ] && [ "$exe" = "$BIN" ]; then echo "$pid"; continue; fi
    if [ -n "$APP_DIR" ] && [ -n "$exe" ] && [[ "$exe" == "$APP_DIR"/* ]]; then echo "$pid"; continue; fi
    if [ "$a0" = "$BIN" ]; then echo "$pid"; continue; fi
    if [ -n "$APP_DIR" ] && [[ "$a0" == "$APP_DIR"/* ]]; then echo "$pid"; continue; fi
    case "${a0##*/}" in sh|bash|dash)
      if [ "$a1" = "$BIN" ] || { [ -n "$APP_DIR" ] && [[ "$a1" == "$APP_DIR"/* ]]; }; then echo "$pid"; fi ;;
    esac
  done
}
PIDS=$(app_pids || true)
if [ -n "$PIDS" ]; then
  if [ "$DRYRUN" = 1 ]; then
    printf '  \033[36mwould stop\033[0m the running app (pid %s)\n' "$(echo $PIDS)"
  else
    # shellcheck disable=SC2086
    kill $PIDS 2>/dev/null || true
    for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
      [ -z "$(app_pids || true)" ] && break
      sleep 0.2
    done
    LEFT_PIDS=$(app_pids || true)
    # shellcheck disable=SC2086
    if [ -n "$LEFT_PIDS" ]; then kill -9 $LEFT_PIDS 2>/dev/null || true; fi
    printf '  stopped the running app\n'
  fi
fi

# ── 2. Hyprland: take the hook line out BEFORE deleting the file it loads ─
HYPR_CHANGED=0
unhook() { # unhook FILE EXTENDED-REGEX — delete the one line the installer added
  local f=$1 re=$2
  [ -f "$f" ] || return 0
  grep -Eq -- "$re" "$f" || return 0
  HYPR_CHANGED=1
  REMOVED=$((REMOVED + 1))
  if [ "$DRYRUN" = 1 ]; then
    printf '  \033[36mwould remove this line from\033[0m %s: %s\n' "$f" "$(grep -E -- "$re" "$f" | head -n 1)"
  else
    # the installer wrote a blank line and then the hook: take both out, so
    # the file ends up exactly as it was before the install
    local n
    while n=$(grep -En -- "$re" "$f" | head -n 1 | cut -d: -f1) && [ -n "$n" ]; do
      if [ "$n" -gt 1 ] && [ -z "$(sed -n "$((n - 1))p" "$f" | tr -d '[:space:]')" ]; then
        sed -i --follow-symlinks "$((n - 1)),${n}d" "$f"
      else
        sed -i --follow-symlinks "${n}d" "$f"
      fi
    done
    printf '  removed the MindPalace line from %s\n' "$f"
  fi
}
unhook "$HYPR_DIR/hyprland.lua"  '^[[:space:]]*require\("(hypr\.)?mindpalace"\)[[:space:]]*$'
unhook "$HYPR_DIR/hyprland.conf" '^[[:space:]]*source[[:space:]]*=.*mindpalace\.conf[[:space:]]*$'
for f in "$HYPR_DIR/mindpalace.lua" "$HYPR_DIR/mindpalace.conf"; do
  if [ -e "$f" ]; then HYPR_CHANGED=1; rm_path "$f"; fi
done

# ── 3. app files ─────────────────────────────────────────────────────
rm_path "$BIN"
rm_path "$BIN_DIR/mindpalace-toggle-tile"      # helper from old versions
if [ -n "$APP_DIR" ]; then rm_path "$APP_DIR"; fi
rm_path "$DESKTOP"
rm_path "$ICON"
# folders the installer made for those files — only if nothing else is in them
if [ "$DRYRUN" = 0 ]; then
  for d in "$HOME/.local/share/icons/hicolor/128x128/apps" "$HOME/.local/share/icons/hicolor/128x128" \
           "$HOME/.local/share/icons/hicolor" "$HOME/.local/share/icons" "$HOME/.local/lib"; do
    [ -d "$d" ] && { rmdir "$d" 2>/dev/null || true; }
  done
fi

# ── 4. autostart entries ─────────────────────────────────────────────
# One is written by the installer (mindpalace.desktop); the app ALSO writes
# its own when "autostart" is on (named after the app, e.g. MindPalace.desktop).
# Match by name in any letter case, or by what the entry starts.
AUTOSTART_DIRS=("$HOME/.config/autostart")
if [ "$CONFIG_HOME/autostart" != "$HOME/.config/autostart" ]; then AUTOSTART_DIRS+=("$CONFIG_HOME/autostart"); fi
for dir in "${AUTOSTART_DIRS[@]}"; do
  [ -d "$dir" ] || continue
  for f in "$dir"/*.desktop; do
    [ -e "$f" ] || continue
    lower=$(basename "$f" | tr '[:upper:]' '[:lower:]')
    if [ "$lower" = "mindpalace.desktop" ] \
       || grep -qF -- "$BIN" "$f" 2>/dev/null \
       || { [ -n "$APP_DIR" ] && grep -qF -- "$APP_DIR/" "$f" 2>/dev/null; }; then
      rm_path "$f"
    fi
  done
done

# ── 5. what the app's web view stores (cache, local storage) ─────────
rm_path "$DATA_HOME/$APP_ID"
rm_path "$CACHE_HOME/$APP_ID"
rm_path "$CONFIG_HOME/$APP_ID"
rm_path "$CACHE_HOME/mindpalace"

# ── 6. refresh the desktop so the launcher entry and bind disappear ──
if [ "$DRYRUN" = 0 ]; then
  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true
  fi
  if [ -f "$HOME/.local/share/icons/hicolor/icon-theme.cache" ] && command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -q -t -f "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true
  fi
  if [ "$HYPR_CHANGED" = 1 ] && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
    hyprctl reload >/dev/null 2>&1 || warn "hyprctl reload reported an error — check ~/.config/hypr"
  fi
fi

# ── 7. palace data: only with --purge, and only the files MindPalace owns ─
PURGED=0
if [ "$PURGE" = 1 ] && [ ! -f "$DATA_DIR/palace.json" ]; then
  warn "no palace found in $DATA_DIR — if yours lives somewhere else, add: --data-dir FOLDER"
elif [ "$PURGE" = 1 ]; then
  GO=1
  if [ "$YES" = 0 ] && [ "$DRYRUN" = 0 ]; then
    echo
    warn "This deletes your notes, images and files in $DATA_DIR. It cannot be undone."
    read -r -p "$(printf '\033[1m?\033[0m Type delete to confirm: ')" REPLY || REPLY=""
    [ "$REPLY" = "delete" ] || { GO=0; note "palace kept"; }
  fi
  if [ "$GO" = 1 ]; then
    for n in palace.json palace.backup.json config.json config.json.tmp SKILLS.md search.log ai.log vault; do
      p="$DATA_DIR/$n"
      [ -e "$p" ] || continue
      REMOVED=$((REMOVED + 1)); PURGED=1
      if [ "$DRYRUN" = 1 ]; then printf '  \033[36mwould remove\033[0m %s\n' "$p"
      else rm -rf -- "$p"; printf '  removed %s\n' "$p"; fi
    done
    if [ "$DRYRUN" = 0 ]; then
      rmdir "$DATA_DIR" 2>/dev/null || { [ -d "$DATA_DIR" ] && note "$DATA_DIR still holds other files — left in place"; }
    fi
  fi
fi

# ── 8. report, then look for anything still carrying the name ────────
echo
if [ "$DRYRUN" = 1 ]; then
  bold "Dry run: $REMOVED item(s) would be removed. Nothing was changed."
  exit 0
fi
if [ "$REMOVED" = 0 ] && [ -z "$PIDS" ]; then
  bold "Nothing to remove — MindPalace is not installed here."
else
  bold "MindPalace removed ($REMOVED item(s))."
fi
if [ -d "$DATA_DIR" ] && [ "$PURGED" = 0 ]; then
  note "your palace is still in $DATA_DIR  (delete it too: $(basename "$0") --purge)"
fi
if [ "$SOURCE_BUILD" = 1 ]; then
  note "tools installed for the build (Rust, Node, system packages) were not removed"
fi

SCAN=()
for d in "$HOME/.config" "$HOME/.cache" "$HOME/.local/bin" "$HOME/.local/lib" "$HOME/.local/share"; do
  [ -d "$d" ] && SCAN+=("$d")
done
LEFT=""
if [ ${#SCAN[@]} -gt 0 ]; then
  LEFT=$( { find "${SCAN[@]}" -maxdepth 5 \( -path "$DATA_DIR" -o -path '*/Trash' \) -prune -o \
            \( -iname '*mindpalace*' -print \) 2>/dev/null || true; } | sort )
fi
MENTIONS=""
if [ -d "$HYPR_DIR" ]; then
  MENTIONS=$(grep -rIil -- 'mindpalace' "$HYPR_DIR" 2>/dev/null || true)
fi
if [ -n "$LEFT" ] || [ -n "$MENTIONS" ]; then
  warn "still on this machine (not created by the installer, so left alone):"
  [ -n "$LEFT" ] && printf '%s\n' "$LEFT" | sed 's/^/      /'
  [ -n "$MENTIONS" ] && printf '%s\n' "$MENTIONS" | sed 's/^/      mentions MindPalace: /'
else
  note "checked ~/.config, ~/.cache and ~/.local — nothing else named MindPalace is left"
fi
exit 0
