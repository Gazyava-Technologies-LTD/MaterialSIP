#!/usr/bin/env bash
set -euo pipefail

# Builds libmaterialsip_core.so for Linux (x86_64 / aarch64) using either:
#   - system libpjproject via pkg-config (--system-pjsip), or
#   - PJSIP (pjproject) built statically from source with OpenSSL + ALSA/PulseAudio.
#
# Output is cached in native/prebuilt/linux-<arch>/libmaterialsip_core.so.

PJ_VERSION="2.18"
JOBS="$(nproc 2>/dev/null || echo 4)"
USE_SYSTEM_PJSIP=0
CLEAN=0
SKIP_SMOKE=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --system-pjsip)
      USE_SYSTEM_PJSIP=1
      shift
      ;;
    --skip-smoke)
      SKIP_SMOKE=1
      shift
      ;;
    --pj-version)
      PJ_VERSION="$2"
      shift 2
      ;;
    --jobs|-j)
      JOBS="$2"
      shift 2
      ;;
    --clean)
      CLEAN=1
      shift
      ;;
    -h|--help)
      cat <<'EOF'
Usage: scripts/build_native_linux.sh [options]

Options:
  --system-pjsip       Link against system libpjproject (via pkg-config)
  --pj-version <ver>   pjproject git tag when building from source (default: 2.18)
  --jobs, -j <N>       Parallel build jobs (default: nproc)
  --clean              Remove cached native Linux build directory before building
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

UNAME_ARCH="$(uname -m)"
case "$UNAME_ARCH" in
  x86_64|amd64)
    ARCH_TAG="x64"
    ;;
  aarch64|arm64)
    ARCH_TAG="arm64"
    ;;
  *)
    ARCH_TAG="$UNAME_ARCH"
    ;;
esac

THIRD_PARTY_DIR="$REPO_ROOT/native/third_party"
PJ_SRC_DIR="$THIRD_PARTY_DIR/pjproject"
BUILD_ROOT="$REPO_ROOT/native/build/linux-$ARCH_TAG"
PJ_BUILD_DIR="$BUILD_ROOT/pjproject-build"
PJ_INSTALL_DIR="$BUILD_ROOT/pjproject-install"
CORE_SRC_DIR="$REPO_ROOT/native/materialsip_core"
CORE_BUILD_DIR="$BUILD_ROOT/core-build"
PREBUILT_DIR="$REPO_ROOT/native/prebuilt/linux-$ARCH_TAG"

if [[ "$CLEAN" -eq 1 && -d "$BUILD_ROOT" ]]; then
  rm -rf "$BUILD_ROOT"
fi

mkdir -p "$THIRD_PARTY_DIR" "$BUILD_ROOT" "$PREBUILT_DIR"

GENERATOR_ARGS=()
if command -v ninja >/dev/null 2>&1; then
  GENERATOR_ARGS=(-G Ninja)
fi

CMAKE_EXTRA_ARGS=()

if [[ "$USE_SYSTEM_PJSIP" -eq 1 ]]; then
  if ! pkg-config --exists libpjproject; then
    echo "Error: --system-pjsip was specified, but pkg-config cannot find libpjproject." >&2
    echo "Install libpjproject-dev (Debian/Ubuntu) or pjproject (Arch Linux)." >&2
    exit 1
  fi
  echo "Using system libpjproject ($(pkg-config --modversion libpjproject))"
else
  if [[ ! -f "$PJ_SRC_DIR/CMakeLists.txt" ]]; then
    echo "Cloning pjproject $PJ_VERSION..."
    git clone --depth 1 --branch "$PJ_VERSION" https://github.com/pjsip/pjproject.git "$PJ_SRC_DIR"
  fi

  if [[ ! -f "$PJ_INSTALL_DIR/lib/cmake/Pj/PjConfig.cmake" && ! -f "$PJ_INSTALL_DIR/lib64/cmake/Pj/PjConfig.cmake" ]]; then
    echo "Configuring pjproject $PJ_VERSION (OpenSSL TLS, static PIC libs)..."
    cmake -S "$PJ_SRC_DIR" -B "$PJ_BUILD_DIR" "${GENERATOR_ARGS[@]}" \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX="$PJ_INSTALL_DIR" \
      -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
      -DBUILD_SHARED_LIBS=OFF \
      -DPJ_WITH_CXX=ON \
      -DPJ_BUILD_APPS=OFF \
      -DBUILD_TESTING=OFF \
      -DPJLIB_WITH_SSL=openssl \
      -DPJMEDIA_WITH_VIDEO=OFF

    echo "Building pjproject on $JOBS parallel jobs..."
    cmake --build "$PJ_BUILD_DIR" --parallel "$JOBS"
    cmake --install "$PJ_BUILD_DIR"
  else
    echo "Using cached pjproject install at $PJ_INSTALL_DIR"
  fi

  CMAKE_EXTRA_ARGS+=(-DCMAKE_PREFIX_PATH="$PJ_INSTALL_DIR")
fi

echo "Configuring and building libmaterialsip_core.so on $JOBS jobs..."
cmake -S "$CORE_SRC_DIR" -B "$CORE_BUILD_DIR" "${GENERATOR_ARGS[@]}" \
  -DCMAKE_BUILD_TYPE=Release \
  "${CMAKE_EXTRA_ARGS[@]}"
cmake --build "$CORE_BUILD_DIR" --parallel "$JOBS"

BUILT_SO="$CORE_BUILD_DIR/libmaterialsip_core.so"
if [[ ! -f "$BUILT_SO" ]]; then
  echo "Error: expected $BUILT_SO was not produced." >&2
  exit 1
fi

cp -f "$BUILT_SO" "$PREBUILT_DIR/libmaterialsip_core.so"
echo "Cached shared library -> $PREBUILT_DIR/libmaterialsip_core.so"

if [[ "$SKIP_SMOKE" -eq 0 && -x "$CORE_BUILD_DIR/materialsip_core_smoke" ]]; then
  echo "Running native smoke test..."
  LD_LIBRARY_PATH="$CORE_BUILD_DIR:${LD_LIBRARY_PATH:-}" "$CORE_BUILD_DIR/materialsip_core_smoke"
  echo "Native Linux PJSIP build & smoke checks PASSED."
fi
