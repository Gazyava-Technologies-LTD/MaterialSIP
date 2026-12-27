#!/usr/bin/env bash
set -euo pipefail

# Builds a Debian/Ubuntu .deb package for MaterialSIP.
#
# Usage:
#   scripts/build_deb.sh [--system-pjsip] [--skip-native] [--from-bundle <dir>]
#                        [--version <ver>] [--arch <amd64|arm64>] [--output-dir <dir>]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

USE_SYSTEM_PJSIP=0
SKIP_NATIVE=0
FROM_BUNDLE=""
VERSION_OVERRIDE=""
ARCH_OVERRIDE=""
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
    --output-dir)
      OUTPUT_DIR="$2"
      shift 2
      ;;
    -h|--help)
      cat <<'EOF'
Usage: scripts/build_deb.sh [options]

Options:
  --system-pjsip         Build libmaterialsip_core.so against system libpjproject-dev
  --skip-native          Skip scripts/build_native_linux.sh (use existing prebuilt .so)
  --from-bundle <dir>    Package an already-built Flutter Linux release bundle directory
  --version <ver>        Override Debian package version (default: parsed from pubspec.yaml)
  --arch <amd64|arm64>   Override Debian architecture (default: dpkg --print-architecture)
  --output-dir <dir>     Destination directory for the .deb artifact (default: dist/)
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if ! command -v dpkg-deb >/dev/null 2>&1; then
  echo "Error: dpkg-deb not found. Install dpkg (Debian/Ubuntu/Kali/Mint)." >&2
  exit 1
fi

# Extract version from pubspec.yaml (e.g. 1.0.0+1 -> 1.0.0-1)
if [[ -n "$VERSION_OVERRIDE" ]]; then
  PKG_VERSION="$VERSION_OVERRIDE"
else
  RAW_VER="$(sed -nE 's/^version:[[:space:]]*([^[:space:]#]+).*/\1/p' "$REPO_ROOT/pubspec.yaml" | head -n1)"
  if [[ -z "$RAW_VER" ]]; then
    echo "Error: failed to parse version from pubspec.yaml" >&2
    exit 1
  fi
  PKG_VERSION="${RAW_VER/+/-}"
fi

# Detect target Debian architecture and Flutter Linux arch tag
if [[ -n "$ARCH_OVERRIDE" ]]; then
  DEB_ARCH="$ARCH_OVERRIDE"
elif command -v dpkg >/dev/null 2>&1; then
  DEB_ARCH="$(dpkg --print-architecture)"
else
  case "$(uname -m)" in
    x86_64|amd64) DEB_ARCH="amd64" ;;
    aarch64|arm64) DEB_ARCH="arm64" ;;
    *) DEB_ARCH="$(uname -m)" ;;
  esac
fi

case "$DEB_ARCH" in
  amd64) FLUTTER_ARCH="x64" ;;
  arm64) FLUTTER_ARCH="arm64" ;;
  *) FLUTTER_ARCH="$DEB_ARCH" ;;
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

STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT
chmod 0755 "$STAGE_DIR"

APP_DEST="$STAGE_DIR/usr/lib/materialsip"
mkdir -p \
  "$STAGE_DIR/DEBIAN" \
  "$APP_DEST" \
  "$STAGE_DIR/usr/bin" \
  "$STAGE_DIR/usr/share/applications" \
  "$STAGE_DIR/usr/share/metainfo" \
  "$STAGE_DIR/usr/share/icons/hicolor/scalable/apps" \
  "$STAGE_DIR/usr/share/icons/hicolor/256x256/apps" \
  "$STAGE_DIR/usr/share/doc/materialsip"

cp -a "$BUNDLE_DIR/." "$APP_DEST/"
chmod 0755 "$APP_DEST/materialsip"

# Ensure libmaterialsip_core.so is bundled in /usr/lib/materialsip/lib/ if prebuilt exists.
if [[ -f "$PREBUILT_SO" && ! -f "$APP_DEST/lib/libmaterialsip_core.so" ]]; then
  mkdir -p "$APP_DEST/lib"
  install -m 0644 "$PREBUILT_SO" "$APP_DEST/lib/libmaterialsip_core.so"
fi

ln -sf "../lib/materialsip/materialsip" "$STAGE_DIR/usr/bin/materialsip"

install -m 0644 \
  "$REPO_ROOT/packaging/linux/io.github.cybertveu.materialsip.desktop" \
  "$STAGE_DIR/usr/share/applications/io.github.cybertveu.materialsip.desktop"

install -m 0644 \
  "$REPO_ROOT/packaging/linux/io.github.cybertveu.materialsip.metainfo.xml" \
  "$STAGE_DIR/usr/share/metainfo/io.github.cybertveu.materialsip.metainfo.xml"

install -m 0644 \
  "$REPO_ROOT/packaging/linux/io.github.cybertveu.materialsip.svg" \
  "$STAGE_DIR/usr/share/icons/hicolor/scalable/apps/io.github.cybertveu.materialsip.svg"

install -m 0644 \
  "$REPO_ROOT/packaging/linux/io.github.cybertveu.materialsip.png" \
  "$STAGE_DIR/usr/share/icons/hicolor/256x256/apps/io.github.cybertveu.materialsip.png"

install -m 0644 "$REPO_ROOT/README.md" "$STAGE_DIR/usr/share/doc/materialsip/README.md"

install -m 0755 "$REPO_ROOT/packaging/deb/postinst" "$STAGE_DIR/DEBIAN/postinst"
install -m 0755 "$REPO_ROOT/packaging/deb/postrm" "$STAGE_DIR/DEBIAN/postrm"

INSTALLED_SIZE="$(du -sk "$STAGE_DIR/usr" | awk '{print $1}')"
EXTRA_DEPENDS=""
if [[ "$USE_SYSTEM_PJSIP" -eq 1 ]]; then
  EXTRA_DEPENDS=", libpjproject2t64 | libpjproject2"
fi

sed \
  -e "s|@VERSION@|$PKG_VERSION|g" \
  -e "s|@ARCH@|$DEB_ARCH|g" \
  -e "s|@INSTALLED_SIZE@|$INSTALLED_SIZE|g" \
  -e "s|@EXTRA_DEPENDS@|$EXTRA_DEPENDS|g" \
  "$REPO_ROOT/packaging/deb/control.in" > "$STAGE_DIR/DEBIAN/control"
chmod 0644 "$STAGE_DIR/DEBIAN/control"

mkdir -p "$OUTPUT_DIR"
OUT_DEB="$OUTPUT_DIR/materialsip_${PKG_VERSION}_${DEB_ARCH}.deb"

if dpkg-deb --help 2>&1 | grep -q -- '--root-owner-group'; then
  dpkg-deb --root-owner-group --build "$STAGE_DIR" "$OUT_DEB"
else
  dpkg-deb --build "$STAGE_DIR" "$OUT_DEB"
fi

echo "Built Debian package: $OUT_DEB"
if [[ "$OUT_DEB" == "$REPO_ROOT/"* ]]; then
  echo "Install with: sudo apt install ./${OUT_DEB#"$REPO_ROOT/"}"
else
  echo "Install with: sudo apt install \"$OUT_DEB\""
fi
