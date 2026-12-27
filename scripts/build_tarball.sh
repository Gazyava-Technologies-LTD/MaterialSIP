#!/usr/bin/env bash
set -euo pipefail

# Builds a portable universal Linux release archive (.tar.zst by default, plus .sha256)
# suitable for GitHub Releases and any Linux distro without a distro package manager.
#
# Usage:
#   scripts/build_tarball.sh [--system-pjsip] [--skip-native] [--from-bundle <dir>]
#                            [--version <ver>] [--arch <x86_64|aarch64>]
#                            [--format <zst|gz|xz>] [--output-dir <dir>]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

USE_SYSTEM_PJSIP=0
SKIP_NATIVE=0
FROM_BUNDLE=""
VERSION_OVERRIDE=""
ARCH_OVERRIDE=""
FORMAT="zst"
OUTPUT_DIR="$REPO_ROOT/dist"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --system-pjsip)
      USE_SYSTEM_PJSIP=1
      shift
      ;;
    --skip-native)
      SKIP_NATIVE=1
      shift
      ;;
    --from-bundle)
      FROM_BUNDLE="$2"
      shift 2
      ;;
    --version)
      VERSION_OVERRIDE="$2"
      shift 2
      ;;
    --arch)
      ARCH_OVERRIDE="$2"
      shift 2
      ;;
    --format)
      FORMAT="$2"
      shift 2
      ;;
    --output-dir)
      OUTPUT_DIR="$2"
      shift 2
      ;;
    -h|--help)
      cat <<'EOF'
Usage: scripts/build_tarball.sh [options]

Options:
  --system-pjsip            Build libmaterialsip_core.so against system libpjproject
  --skip-native             Skip scripts/build_native_linux.sh (use cached .so)
  --from-bundle <dir>       Archive an already-built Flutter Linux release bundle
  --version <ver>           Override release version (default: pubspec.yaml semver)
  --arch <x86_64|aarch64>   Override target architecture label (default: uname -m)
  --format <zst|gz|xz>      Archive compression format (default: zst -> .tar.zst)
  --output-dir <dir>        Destination directory (default: dist/)
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

case "$FORMAT" in
  zst)
    if ! command -v zstd >/dev/null 2>&1; then
      echo "Error: zstd not found. Install zstd (apt/pacman/nix) or use --format gz." >&2
      exit 1
    fi
    EXT="tar.zst"
    ;;
  gz)
    EXT="tar.gz"
    ;;
  xz)
    if ! command -v xz >/dev/null 2>&1; then
      echo "Error: xz not found." >&2
      exit 1
    fi
    EXT="tar.xz"
    ;;
  *)
    echo "Error: unsupported --format '$FORMAT' (expected: zst, gz, xz)." >&2
    exit 1
    ;;
esac

if [[ -n "$VERSION_OVERRIDE" ]]; then
  APP_VERSION="$VERSION_OVERRIDE"
else
  RAW_VER="$(sed -nE 's/^version:[[:space:]]*([^[:space:]#]+).*/\1/p' "$REPO_ROOT/pubspec.yaml" | head -n1)"
  if [[ -z "$RAW_VER" ]]; then
    echo "Error: failed to parse version from pubspec.yaml" >&2
    exit 1
  fi
  APP_VERSION="${RAW_VER%%+*}"
fi

if [[ -n "$ARCH_OVERRIDE" ]]; then
  RELEASE_ARCH="$ARCH_OVERRIDE"
else
  case "$(uname -m)" in
    x86_64|amd64) RELEASE_ARCH="x86_64" ;;
    aarch64|arm64) RELEASE_ARCH="aarch64" ;;
    *) RELEASE_ARCH="$(uname -m)" ;;
  esac
fi

case "$RELEASE_ARCH" in
  x86_64|amd64) FLUTTER_ARCH="x64" ;;
  aarch64|arm64) FLUTTER_ARCH="arm64" ;;
  *) FLUTTER_ARCH="$RELEASE_ARCH" ;;
esac

PREBUILT_SO="$REPO_ROOT/native/prebuilt/linux-$FLUTTER_ARCH/libmaterialsip_core.so"

if [[ -n "$FROM_BUNDLE" ]]; then
  BUNDLE_DIR="$(cd "$FROM_BUNDLE" && pwd)"
else
  if [[ "$SKIP_NATIVE" -eq 0 ]]; then
    NATIVE_ARGS=()
    if [[ "$USE_SYSTEM_PJSIP" -eq 1 ]]; then
      NATIVE_ARGS+=(--system-pjsip)
    fi
    if [[ ! -f "$PREBUILT_SO" || "$USE_SYSTEM_PJSIP" -eq 1 ]]; then
      "$REPO_ROOT/scripts/build_native_linux.sh" "${NATIVE_ARGS[@]}"
    else
      echo "Using cached native core: $PREBUILT_SO"
    fi
  fi

  if ! command -v flutter >/dev/null 2>&1; then
    echo "Error: flutter not found in PATH." >&2
    exit 1
  fi

  echo "Building Flutter Linux release bundle ($FLUTTER_ARCH)..."
  (
    cd "$REPO_ROOT"
    flutter config --enable-linux-desktop >/dev/null
    flutter pub get
    flutter build linux --release
  )
  BUNDLE_DIR="$REPO_ROOT/build/linux/$FLUTTER_ARCH/release/bundle"
fi

if [[ ! -f "$BUNDLE_DIR/materialsip" ]]; then
  echo "Error: expected Flutter Linux bundle executable at $BUNDLE_DIR/materialsip" >&2
  exit 1
fi

ARCHIVE_BASE="materialsip-${APP_VERSION}-linux-${RELEASE_ARCH}"
STAGE_ROOT="$(mktemp -d)"
trap 'rm -rf "$STAGE_ROOT"' EXIT
chmod 0755 "$STAGE_ROOT"

PKG_ROOT="$STAGE_ROOT/$ARCHIVE_BASE"
mkdir -p \
  "$PKG_ROOT" \
  "$PKG_ROOT/share/applications" \
  "$PKG_ROOT/share/metainfo" \
  "$PKG_ROOT/share/icons/hicolor/scalable/apps" \
  "$PKG_ROOT/share/icons/hicolor/256x256/apps"

cp -a "$BUNDLE_DIR/." "$PKG_ROOT/"
chmod 0755 "$PKG_ROOT/materialsip"

if [[ -f "$PREBUILT_SO" && ! -f "$PKG_ROOT/lib/libmaterialsip_core.so" ]]; then
  mkdir -p "$PKG_ROOT/lib"
  install -m 0644 "$PREBUILT_SO" "$PKG_ROOT/lib/libmaterialsip_core.so"
fi

install -m 0644 \
  "$REPO_ROOT/packaging/linux/io.github.cybertveu.materialsip.desktop" \
  "$PKG_ROOT/share/applications/io.github.cybertveu.materialsip.desktop"

install -m 0644 \
  "$REPO_ROOT/packaging/linux/io.github.cybertveu.materialsip.metainfo.xml" \
  "$PKG_ROOT/share/metainfo/io.github.cybertveu.materialsip.metainfo.xml"

install -m 0644 \
  "$REPO_ROOT/packaging/linux/io.github.cybertveu.materialsip.svg" \
  "$PKG_ROOT/share/icons/hicolor/scalable/apps/io.github.cybertveu.materialsip.svg"

install -m 0644 \
  "$REPO_ROOT/packaging/linux/io.github.cybertveu.materialsip.png" \
  "$PKG_ROOT/share/icons/hicolor/256x256/apps/io.github.cybertveu.materialsip.png"

install -m 0755 "$REPO_ROOT/packaging/linux/portable_install.sh" "$PKG_ROOT/install.sh"
install -m 0755 "$REPO_ROOT/packaging/linux/portable_uninstall.sh" "$PKG_ROOT/uninstall.sh"
install -m 0644 "$REPO_ROOT/README.md" "$PKG_ROOT/README.md"

mkdir -p "$OUTPUT_DIR"
OUT_ARCHIVE="$OUTPUT_DIR/${ARCHIVE_BASE}.${EXT}"

# Normalize ownership to root:root when GNU tar supports --owner/--group
TAR_FLAGS=(--sort=name --owner=0 --group=0 --numeric-owner)
if ! tar --help 2>&1 | grep -q -- '--sort='; then
  TAR_FLAGS=()
fi

case "$FORMAT" in
  zst)
    tar "${TAR_FLAGS[@]}" -C "$STAGE_ROOT" -cf - "$ARCHIVE_BASE" | zstd -T0 -19 -q -f -o "$OUT_ARCHIVE"
    ;;
  gz)
    tar "${TAR_FLAGS[@]}" -C "$STAGE_ROOT" -czf "$OUT_ARCHIVE" "$ARCHIVE_BASE"
    ;;
  xz)
    tar "${TAR_FLAGS[@]}" -C "$STAGE_ROOT" -cf - "$ARCHIVE_BASE" | xz -T0 -9 > "$OUT_ARCHIVE"
    ;;
esac

if command -v sha256sum >/dev/null 2>&1; then
  (
    cd "$OUTPUT_DIR"
    sha256sum "$(basename "$OUT_ARCHIVE")" > "$(basename "$OUT_ARCHIVE").sha256"
  )
fi

echo "Built portable Linux archive: $OUT_ARCHIVE"
if [[ -f "${OUT_ARCHIVE}.sha256" ]]; then
  echo "Checksum written: ${OUT_ARCHIVE}.sha256"
fi
if [[ "$FORMAT" == "zst" ]]; then
  echo "Run portable: tar --zstd -xf $(basename "$OUT_ARCHIVE") && ./${ARCHIVE_BASE}/materialsip"
else
  echo "Run portable: tar -xf $(basename "$OUT_ARCHIVE") && ./${ARCHIVE_BASE}/materialsip"
fi
echo "Or install to ~/.local: ./${ARCHIVE_BASE}/install.sh"
