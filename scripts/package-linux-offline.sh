#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  Builds the OFFLINE Linux package:  dist/MindPalace-linux-offline.zip
#  (README + a self-extracting install.sh with a prebuilt AppImage inside
#   + uninstall.sh)
#
#  Run this ON A LINUX MACHINE (e.g. your Omarchy box) from the repo or
#  an extracted MindPalace-source.zip. The BUILD machine needs internet
#  and the normal build deps (see README.md); the package it produces
#  installs fully offline on other machines.
#
#  Usage:  ./scripts/package-linux-offline.sh [--skip-build]
#    --skip-build   reuse an existing AppImage instead of rebuilding
# ──────────────────────────────────────────────────────────────────────
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
SKIP_BUILD=0
[ "${1:-}" = "--skip-build" ] && SKIP_BUILD=1

command -v node >/dev/null 2>&1 || { echo "node not found — see README.md"; exit 1; }
command -v cargo >/dev/null 2>&1 || { echo "cargo not found — see README.md (rustup.rs)"; exit 1; }

# ── 1. Build the AppImage (bundles WebKitGTK → runs anywhere) ────────
if [ "$SKIP_BUILD" = 0 ]; then
  echo ">> Building the AppImage (first Rust build takes a while)..."
  ( cd "$REPO/app" && npm install && npm run tauri build -- --bundles appimage )
fi
APPIMAGE=$(ls -t "$REPO"/app/src-tauri/target/release/bundle/appimage/*.AppImage 2>/dev/null | head -n 1 || true)
if [ -z "$APPIMAGE" ]; then
  echo "No AppImage found under app/src-tauri/target/release/bundle/appimage/ — build failed?" >&2
  exit 1
fi
echo ">> AppImage: $APPIMAGE ($(du -h "$APPIMAGE" | cut -f1))"

# ── 2. Payload tarball: AppImage + helpers ───────────────────────────
STAGE=$(mktemp -d /tmp/mindpalace-offline.XXXXXX)
trap 'rm -rf "$STAGE"' EXIT
cp "$APPIMAGE" "$STAGE/MindPalace.AppImage"
cp "$REPO/app/src-tauri/icons/128x128.png" "$STAGE/icon.png"
TGZ="$STAGE/payload.tgz"
tar -czf "$TGZ" -C "$STAGE" MindPalace.AppImage icon.png

# ── 3. Self-extracting installer (staged in /tmp, never in dist/) ────
NAME="MindPalace-linux-offline"
OUT="$STAGE/$NAME"
mkdir -p "$OUT"
TEMPLATE="$REPO/installer-templates/install-offline.sh"
# template must end with the __ARCHIVE__ marker line
tail -n 1 "$TEMPLATE" | grep -q '^__ARCHIVE__$' || { echo "install-offline.sh must end with __ARCHIVE__"; exit 1; }
# (sed strips any Windows line endings the source tree may have picked up)
sed 's/\r$//' "$TEMPLATE" > "$OUT/install.sh"
base64 "$TGZ" >> "$OUT/install.sh"
# uninstall.sh ships beside it; install.sh --uninstall runs it
sed 's/\r$//' "$REPO/installer-templates/uninstall.sh" > "$OUT/uninstall.sh"
chmod +x "$OUT/install.sh" "$OUT/uninstall.sh"
cp "$REPO/installer-templates/README-linux-offline.md" "$OUT/README.md"

# ── 4. Shipping zip: the only thing written to dist/ ─────────────────
mkdir -p "$REPO/dist"
ZIP="$REPO/dist/$NAME.zip"
rm -f "$ZIP"
if command -v zip >/dev/null 2>&1; then
  ( cd "$STAGE" && zip -qr "$ZIP" "$NAME" )
elif command -v python3 >/dev/null 2>&1; then
  ( cd "$STAGE" && python3 -c "import shutil,sys; shutil.make_archive(sys.argv[1][:-4],'zip','.',sys.argv[2])" "$ZIP" "$NAME" )
else
  rm -rf "$REPO/dist/$NAME"
  cp -r "$OUT" "$REPO/dist/$NAME"
  echo "!! neither zip nor python3 found — ship the dist/$NAME/ folder as-is"
  exit 0
fi

echo
echo "Done:"
ls -lh "$ZIP"
echo "Extract it on any Linux machine and run ./install.sh (no internet needed)"
