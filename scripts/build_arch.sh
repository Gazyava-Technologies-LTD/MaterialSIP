#!/usr/bin/env bash
set -euo pipefail

# Builds an Arch Linux .pkg.tar.zst package from the current MaterialSIP checkout.
# Any extra arguments are forwarded directly to makepkg (e.g. -s, -i, --nodeps).
#
# Usage:
#   scripts/build_arch.sh [makepkg options...]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ARCH_DIR="$REPO_ROOT/packaging/arch"
DIST_DIR="$REPO_ROOT/dist"

if ! command -v makepkg >/dev/null 2>&1; then
  echo "Error: makepkg not found. Run this script on Arch Linux (or an Arch container/chroot)." >&2
  exit 1
fi

PKGVER="$(sed -nE 's/^pkgver=([^[:space:]#]+).*/\1/p' "$ARCH_DIR/PKGBUILD" | head -n1)"
if [[ -z "$PKGVER" ]]; then
  echo "Error: could not read pkgver from $ARCH_DIR/PKGBUILD" >&2
  exit 1
fi

TARBALL="$ARCH_DIR/materialsip-${PKGVER}.tar.gz"
cleanup() {
  rm -f "$TARBALL"
}
trap cleanup EXIT

echo "Creating source tarball $TARBALL..."
tar -czf "$TARBALL" \
  -C "$REPO_ROOT" \
  --transform="s|^\.|materialsip-${PKGVER}|" \
  --exclude='./.git' \
  --exclude='./.dart_tool' \
  --exclude='./build' \
  --exclude='./dist' \
  --exclude='./result' \
  --exclude='./result-*' \
  --exclude='./MicroSIP' \
  --exclude='./MicroSIP2' \
  --exclude='./native/build' \
  --exclude='./native/third_party' \
  --exclude='./native/prebuilt' \
  --exclude='./packaging/arch/src' \
  --exclude='./packaging/arch/pkg' \
  --exclude='./packaging/arch/*.tar.gz' \
  --exclude='./packaging/arch/*.pkg.tar.*' \
  --exclude='./AGENTS.local.md' \
  --exclude='./SESSION.md' \
  .

echo "Running makepkg (PKGEXT=.pkg.tar.zst)..."
(
  cd "$ARCH_DIR"
  PKGEXT='.pkg.tar.zst' makepkg -f "$@"
)

mkdir -p "$DIST_DIR"
shopt -s nullglob
PKGS=("$ARCH_DIR"/materialsip-"${PKGVER}"-*.pkg.tar.zst)
if [[ ${#PKGS[@]} -eq 0 ]]; then
  echo "Error: no .pkg.tar.zst artifact found in $ARCH_DIR" >&2
  exit 1
fi

for pkg in "${PKGS[@]}"; do
  cp -f "$pkg" "$DIST_DIR/"
  echo "Built Arch package: $DIST_DIR/$(basename "$pkg")"
done
echo "Install with: sudo pacman -U ./dist/$(basename "${PKGS[0]}")"
