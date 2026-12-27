# Building and packaging MaterialSIP

This guide covers building MaterialSIP from source and producing distributable packages for Windows, Linux (`.tar.zst`, `.deb`, Arch `.pkg.tar.zst`, Nix), and Android (signed split-ABI `.apk` and `.aab`).

## Common prerequisites

- **Flutter:** 3.50.4 or newer (Dart SDK `^3.14.4`)
- **Git:** required for fetching PJSIP when building from source

Verify your Flutter toolchain:

```bash
flutter doctor
flutter analyze
flutter test
```

---

## Windows (x64)

### Prerequisites

- Visual Studio 2022 or 2026 with **Desktop development with C++** (includes MSVC, CMake, and Ninja)
- Windows 10/11 SDK

### 1. Build PJSIP 2.18 and `materialsip_core.dll`

The build script clones `pjproject 2.18`, builds static libraries with Windows Schannel TLS and WASAPI using Ninja across all CPU cores, compiles `materialsip_core.dll`, caches it to `native/prebuilt/windows-x64/materialsip_core.dll`, and runs the native C++ smoke test:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build_native.ps1
```

Useful flags:
- `-Clean`: wipe `native/build/` and rebuild PJSIP from scratch.
- `-Jobs 12`: override parallel build thread count.
- `-PjVersion 2.18`: override the `pjproject` tag.

Subsequent `flutter run` and `flutter build windows` calls reuse the cached DLL without recompiling PJSIP.

### 2. Build the Flutter application

`windows/CMakeLists.txt` enables `/MP` for parallel compilation of the Win32 runner:

```powershell
flutter build windows --release
```

Output bundle: `build\windows\x64\runner\Release\materialsip.exe` (includes `materialsip_core.dll`).

---

## Linux native core (`libmaterialsip_core.so`)

`native/materialsip_core/CMakeLists.txt` supports two ways to locate PJSIP:
1. **Static PJSIP 2.18 (default in `build_native_linux.sh`, `build_tarball.sh`, `build_deb.sh`):** builds `pjproject 2.18` with `-DCMAKE_POSITION_INDEPENDENT_CODE=ON` and OpenSSL TLS, embedding PJSIP into `libmaterialsip_core.so` so the binary is portable across distributions.
2. **System `libpjproject` via `pkg-config` (`--system-pjsip`, Arch `PKGBUILD`, Nix):** links dynamically against the distribution's `pjproject` package.

```bash
# Static PJSIP 2.18
./scripts/build_native_linux.sh

# Or link against system libpjproject
./scripts/build_native_linux.sh --system-pjsip
```

The resulting library is cached in `native/prebuilt/linux-<arch>/libmaterialsip_core.so` (`x64` or `arm64`) and automatically bundled into `build/linux/<arch>/release/bundle/lib/` during `flutter build linux --release`.

---

## Linux universal portable archive (`.tar.zst`)

Builds a self-contained archive suitable for GitHub Releases and any Linux distribution without a distro-specific package manager.

Prerequisites (Debian/Ubuntu example):

```bash
sudo apt install -y build-essential clang cmake ninja-build pkg-config git zstd \
  libgtk-3-dev liblzma-dev libsqlite3-dev libssl-dev libasound2-dev libpulse-dev libopus-dev
```

Build:

```bash
./scripts/build_tarball.sh                   # dist/materialsip-1.0.0-linux-<arch>.tar.zst (+ .sha256)
./scripts/build_tarball.sh --format gz       # alternative .tar.gz
./scripts/build_tarball.sh --format xz       # alternative .tar.xz
./scripts/build_tarball.sh --system-pjsip    # link against system libpjproject
```

Run directly or install into the desktop menu:

```bash
tar --zstd -xf dist/materialsip-1.0.0-linux-*.tar.zst
./materialsip-1.0.0-linux-*/materialsip
./materialsip-1.0.0-linux-*/install.sh                    # installs to ~/.local
sudo ./materialsip-1.0.0-linux-*/install.sh --prefix /usr/local
```

---

## Debian / Ubuntu / Linux Mint / Kali (`.deb`)

Prerequisites:

```bash
sudo apt install -y build-essential clang cmake ninja-build pkg-config git dpkg-dev \
  libgtk-3-dev liblzma-dev libsqlite3-dev libssl-dev libasound2-dev libpulse-dev libopus-dev
```

Build and install:

```bash
./scripts/build_deb.sh                       # static PJSIP 2.18
# or:
sudo apt install -y libpjproject-dev
./scripts/build_deb.sh --system-pjsip        # system libpjproject

sudo apt install ./dist/materialsip_*.deb
```

The generated `.deb` uses `t64` transition alternatives (`libgtk-3-0t64 | libgtk-3-0`, `libasound2t64 | libasound2`, `libssl3t64 | libssl3`) so it installs cleanly on both Debian 12 / Ubuntu 22.04 and Debian 13 / Ubuntu 24.04+.

You can also package a pre-built Flutter bundle in CI with `--from-bundle <bundle-dir>`.

---

## Arch Linux (`.pkg.tar.zst`)

Prerequisites:

```bash
sudo pacman -S --needed base-devel clang cmake ninja pkgconf git gtk3 sqlite \
  pjproject openssl alsa-lib libpulse opus libepoxy fontconfig hicolor-icon-theme
```

Install Flutter (`flutter-bin` from AUR or official SDK in `/opt/flutter/bin` or `PATH`).

Build from the repository root:

```bash
./scripts/build_arch.sh                      # forwards extra args to makepkg (e.g. -s, -i)
sudo pacman -U ./dist/materialsip-*.pkg.tar.zst
```

Notes:
- `packaging/arch/PKGBUILD` enforces `PKGEXT='.pkg.tar.zst'` (via `scripts/build_arch.sh`) and `options=('!lto')`.
- During `prepare()`, `sqlite3` is configured to use Arch's `/usr/lib/libsqlite3.so` so builds do not fetch prebuilt SQLite binaries from the network.

---

## Nix / NixOS (`flake.nix`)

Targets `x86_64-linux` and `aarch64-linux`:

```bash
# Build MaterialSIP package -> ./result/bin/materialsip
nix build

# Build only the native PJSIP C-ABI library
nix build .#materialsip-core

# Run directly
nix run

# Enter development shell (Flutter, CMake, Ninja, GTK3, PJSIP, SQLite, dpkg, zstd)
nix develop
```

Using the overlay in NixOS (`flake.nix` of your system config):

```nix
{
  inputs.materialsip.url = "github:Gazyava-Technologies-LTD/MaterialSIP";
  # Add inputs.materialsip.overlays.default to nixpkgs.overlays,
  # then include pkgs.materialsip in environment.systemPackages.
}
```

Sandbox notes:
- `nix/package.nix` uses `flutter.buildFlutterApplication` with `autoPubspecLock = ../pubspec.lock;` and patches `pubspec.yaml` in `postPatch` so `sqlite3` loads `pkgs.sqlite` instead of attempting a network download.
- `nixpkgs` must provide a Flutter version compatible with `sdk: ^3.14.4` and `material_ui: ^1.1.0`.

---

## Android (`.apk` with ABI splits and `.aab`)

### Prerequisites

- Android SDK (API 36) and JDK 17 or 21
- Accepted Android SDK licenses (`flutter doctor --android-licenses`)

### 1. Signing configuration

Release builds require a signing key configured via either:
- Local file `android/key.properties` (ignored by Git; see `android/key.properties.example`), or
- Environment variables (for CI):
  - `MATERIALSIP_KEYSTORE_PATH`
  - `MATERIALSIP_KEYSTORE_PASSWORD`
  - `MATERIALSIP_KEY_ALIAS`
  - `MATERIALSIP_KEY_PASSWORD`

Generate a local 4096-bit RSA PKCS12 keystore and `android/key.properties`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\create_android_keystore.ps1
```

To run a debug-signed release build without a keystore (for example in PR CI), pass `-PallowDebugSigning=true` to Gradle.

### 2. Build signed split-ABI APKs

```powershell
# Windows (produces arm64-v8a, armeabi-v7a, x86_64 APKs + SHA-256 in dist/)
powershell -ExecutionPolicy Bypass -File .\scripts\build_apk.ps1

# Universal APK or Google Play App Bundle
powershell -ExecutionPolicy Bypass -File .\scripts\build_apk.ps1 -Universal
powershell -ExecutionPolicy Bypass -File .\scripts\build_apk.ps1 -AppBundle
```

On Linux / macOS:

```bash
./scripts/build_apk.sh               # split-per-abi APKs
./scripts/build_apk.sh --universal   # single universal APK
./scripts/build_apk.sh --aab         # App Bundle
```

Notes:
- Both build scripts pass `-t lib/main.dart` explicitly to work around a Windows backslash target-path escaping issue in Flutter 3.50.4.
- `android/app/build.gradle.kts` includes `native/prebuilt/android/` in `jniLibs`. Placing Android NDK builds of `libmaterialsip_core.so` under `native/prebuilt/android/{arm64-v8a,armeabi-v7a,x86_64}/` automatically bundles each library into its matching split APK. Until those NDK binaries are built, Android builds operate in Demo mode.
