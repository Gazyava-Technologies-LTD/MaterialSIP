#!/usr/bin/env bash
set -euo pipefail

# Installs portable MaterialSIP into ~/.local (default, no root required)
# or into a custom prefix such as /usr/local (with --prefix /usr/local).

PREFIX="${HOME}/.local"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --prefix)
      PREFIX="$2"
      shift 2
      ;;
    -h|--help)
      cat <<'EOF'
Usage: ./install.sh [--prefix <dir>]

Installs MaterialSIP into <prefix> (default: ~/.local).
Examples:
  ./install.sh                     # user install (~/.local)
  sudo ./install.sh --prefix /usr/local  # system-wide install
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$PREFIX/lib/materialsip"
BIN_DIR="$PREFIX/bin"
APPS_DIR="$PREFIX/share/applications"
META_DIR="$PREFIX/share/metainfo"
ICON_SVG_DIR="$PREFIX/share/icons/hicolor/scalable/apps"
ICON_PNG_DIR="$PREFIX/share/icons/hicolor/256x256/apps"

mkdir -p "$APP_DIR" "$BIN_DIR" "$APPS_DIR" "$META_DIR" "$ICON_SVG_DIR" "$ICON_PNG_DIR"

rm -rf "$APP_DIR/data" "$APP_DIR/lib" "$APP_DIR/materialsip"
cp -a "$SRC_DIR/materialsip" "$SRC_DIR/lib" "$SRC_DIR/data" "$APP_DIR/"
chmod 0755 "$APP_DIR/materialsip"

ln -sf "../lib/materialsip/materialsip" "$BIN_DIR/materialsip"

# Rewrite Exec= when installing into a non-standard prefix not guaranteed on desktop PATH.
if [[ "$PREFIX" == "/usr" || "$PREFIX" == "/usr/local" ]]; then
  install -m 0644 \
    "$SRC_DIR/share/applications/io.github.cybertveu.materialsip.desktop" \
    "$APPS_DIR/io.github.cybertveu.materialsip.desktop"
else
  sed "s|^Exec=materialsip|Exec=$BIN_DIR/materialsip|" \
    "$SRC_DIR/share/applications/io.github.cybertveu.materialsip.desktop" \
    > "$APPS_DIR/io.github.cybertveu.materialsip.desktop"
  chmod 0644 "$APPS_DIR/io.github.cybertveu.materialsip.desktop"
fi

install -m 0644 \
  "$SRC_DIR/share/metainfo/io.github.cybertveu.materialsip.metainfo.xml" \
  "$META_DIR/io.github.cybertveu.materialsip.metainfo.xml"

install -m 0644 \
  "$SRC_DIR/share/icons/hicolor/scalable/apps/io.github.cybertveu.materialsip.svg" \
  "$ICON_SVG_DIR/io.github.cybertveu.materialsip.svg"

install -m 0644 \
  "$SRC_DIR/share/icons/hicolor/256x256/apps/io.github.cybertveu.materialsip.png" \
  "$ICON_PNG_DIR/io.github.cybertveu.materialsip.png"

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database -q "$APPS_DIR" || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q -t -f "$PREFIX/share/icons/hicolor" || true
fi

echo "Installed MaterialSIP into $PREFIX"
echo "Run with: $BIN_DIR/materialsip"
