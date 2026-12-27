#!/usr/bin/env bash
set -euo pipefail

# Builds signed Android release APKs split per ABI (arm64-v8a, armeabi-v7a, x86_64)
# and copies versioned artifacts + SHA-256 checksums into dist/.
#
# Usage:
#   scripts/build_apk.sh [--universal | --aab] [--output-dir <dir>]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

MODE="split"
OUTPUT_DIR="$REPO_ROOT/dist"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --universal)
      MODE="universal"
      shift
      ;;
    --aab)
      MODE="aab"
      shift
      ;;
    --output-dir)
      OUTPUT_DIR="$2"
      shift 2
      ;;
    -h|--help)
      cat <<'EOF'
Usage: scripts/build_apk.sh [options]

Options:
  --universal          Build a single universal APK instead of ABI splits
  --aab                Build a Google Play Android App Bundle (.aab)
  --output-dir <dir>   Destination directory (default: dist/)
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

RAW_VER="$(sed -nE 's/^version:[[:space:]]*([^[:space:]#]+).*/\1/p' "$REPO_ROOT/pubspec.yaml" | head -n1)"
APP_VER="${RAW_VER%%+*}"
APP_VER="${APP_VER:-1.0.0}"

mkdir -p "$OUTPUT_DIR"
cd "$REPO_ROOT"

if [[ "$MODE" == "aab" ]]; then
  flutter build appbundle --release -t lib/main.dart --obfuscate --split-debug-info=build/app/outputs/symbols
  DST="$OUTPUT_DIR/materialsip-${APP_VER}-android.aab"
  cp -f build/app/outputs/bundle/release/app-release.aab "$DST"
  (cd "$OUTPUT_DIR" && sha256sum "$(basename "$DST")" > "$(basename "$DST").sha256")
  echo "Built AAB -> $DST"
elif [[ "$MODE" == "universal" ]]; then
  flutter build apk --release -t lib/main.dart --obfuscate --split-debug-info=build/app/outputs/symbols
  DST="$OUTPUT_DIR/materialsip-${APP_VER}-android-universal.apk"
  cp -f build/app/outputs/flutter-apk/app-release.apk "$DST"
  (cd "$OUTPUT_DIR" && sha256sum "$(basename "$DST")" > "$(basename "$DST").sha256")
  echo "Built universal APK -> $DST"
else
  flutter build apk --release --split-per-abi -t lib/main.dart --obfuscate --split-debug-info=build/app/outputs/symbols
  SUM_FILE="$OUTPUT_DIR/materialsip-${APP_VER}-android-apks.sha256"
  : > "$SUM_FILE"
  for abi in arm64-v8a armeabi-v7a x86_64; do
    SRC="build/app/outputs/flutter-apk/app-${abi}-release.apk"
    if [[ -f "$SRC" ]]; then
      DST_NAME="materialsip-${APP_VER}-android-${abi}.apk"
      cp -f "$SRC" "$OUTPUT_DIR/$DST_NAME"
      (cd "$OUTPUT_DIR" && sha256sum "$DST_NAME" >> "$SUM_FILE")
      echo "Built split APK ($abi) -> $OUTPUT_DIR/$DST_NAME"
    fi
  done
  echo "Checksums -> $SUM_FILE"
fi
