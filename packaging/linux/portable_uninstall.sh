#!/usr/bin/env bash
set -euo pipefail

# Removes a portable MaterialSIP installation created by install.sh.

PREFIX="${HOME}/.local"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --prefix)
      PREFIX="$2"
      shift 2
      ;;
    -h|--help)
      cat <<'EOF'
Usage: ./uninstall.sh [--prefix <dir>]

Uninstalls MaterialSIP from <prefix> (default: ~/.local).
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

rm -rf "$PREFIX/lib/materialsip"
rm -f "$PREFIX/bin/materialsip"
rm -f "$PREFIX/share/applications/io.github.cybertveu.materialsip.desktop"
rm -f "$PREFIX/share/metainfo/io.github.cybertveu.materialsip.metainfo.xml"
rm -f "$PREFIX/share/icons/hicolor/scalable/apps/io.github.cybertveu.materialsip.svg"
rm -f "$PREFIX/share/icons/hicolor/256x256/apps/io.github.cybertveu.materialsip.png"

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database -q "$PREFIX/share/applications" || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q -t -f "$PREFIX/share/icons/hicolor" || true
fi

echo "Removed MaterialSIP from $PREFIX"
