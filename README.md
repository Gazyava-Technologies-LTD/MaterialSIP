<p align="center">
  <img src="assets/icons/materialsip_1c_dark.png" width="96" height="96" alt="MaterialSIP icon" />
</p>

<h1 align="center">MaterialSIP</h1>

<p align="center">
  Material Design 3 / Material You SIP softphone powered by Flutter and native PJSIP (pjsua2).
  <br />
  <a href="README.ru.md">Русская версия</a> ·
  <a href="docs/BUILDING.md">Building</a> ·
  <a href="docs/ARCHITECTURE.md">Architecture</a> ·
  <a href="docs/SIP_CONFIGURATION.md">SIP configuration</a>
</p>

MaterialSIP is a cross-platform SIP softphone modeled on the feature set of MicroSIP 3.23.11, rebuilt with an adaptive Material Design 3 (M3 Expressive) interface and a native PJSIP 2.18 (`pjsua2`) telephony bridge over Dart FFI.

## Features

- **Native SIP and media core:** PJSIP 2.18 (`pjsua2`) via a thin C-ABI shared library (`materialsip_core.dll` on Windows, `libmaterialsip_core.so` on Linux) supporting UDP, TCP, and TLS (Windows Schannel / OpenSSL), SRTP (SDES optional and mandatory), STUN/ICE, WASAPI / ALSA / PulseAudio / PipeWire, and Opus, PCMA, PCMU, and G.722 codecs.
- **Built-in Demo simulator:** Exercise outbound calls, incoming call popups, registration errors, hold, transfer, conference, and audio level meters without connecting to a PBX.
- **Call control:** Multi-line calls, DTMF keypad (with local ITU-T tones and keyboard input), hold/resume, blind and attended transfers, multi-party conference merge/split, call recording (WAV), live input/output audio level meters, and hangup confirmation tone.
- **Accounts, history, and contacts:** Multiple SIP accounts with single-active switching, call log with SIP status details, and searchable contacts stored in local SQLite. Account passwords are encrypted with Windows DPAPI (`CryptProtectData`) on Windows, and database file permissions are restricted to `0700`/`0600` on Linux.
- **Adaptive Material You UI:** Dynamic seed color from the Windows DWM accent (or manual seed), light/dark/system themes, four color scheme variants (`Expressive`, `Vibrant`, `Tonal`, `Fidelity`), shape-morphing controls, and responsive breakpoints (`Compact < 600 px`, `Medium 600-839 px`, `Expanded >= 840 px`, down to `340x560`).
- **OS integration:** On Windows, a native Win32 system tray with live SIP status icons, minimize-to-tray, always-on-top, and a standalone themed incoming call popup. On Linux, a GTK3 runner with `.desktop` (`sip:`, `sips:`, `tel:`), AppStream metainfo, and hicolor SVG/PNG icons.
- **Localization:** Russian (`ru`), English (`en`), and Latvian (`lv`), auto-detected from the OS or selectable in Settings.

## Platform and package support

| Target | Format / output | Native PJSIP status | Build command |
| :--- | :--- | :--- | :--- |
| Windows x64 | Release bundle (`materialsip.exe` + `materialsip_core.dll`) | Built & verified (Schannel TLS + WASAPI) | `scripts/build_native.ps1` then `flutter build windows --release` |
| Linux (universal) | Portable `.tar.zst` (+ `.sha256`, `install.sh`) | Static PJSIP 2.18 or `--system-pjsip` | `./scripts/build_tarball.sh` |
| Debian / Ubuntu / Mint / Kali | `.deb` package | Static PJSIP 2.18 or `--system-pjsip` | `./scripts/build_deb.sh` |
| Arch Linux | `.pkg.tar.zst` (`PKGBUILD`) | Links system `pjproject` | `./scripts/build_arch.sh` |
| Nix / NixOS | Flake (`x86_64-linux`, `aarch64-linux`) | Links `pkgs.pjsip` | `nix build` / `nix run` |
| Android (API 24+) | Signed split-ABI `.apk` (`arm64-v8a`, `armeabi-v7a`, `x86_64`) / `.aab` | Packaging base ready (Demo mode until Android NDK `libmaterialsip_core.so` is added) | `scripts/build_apk.ps1` or `./scripts/build_apk.sh` |

## Quick start

### Windows

Prerequisites: Flutter 3.50+ (Dart 3.14+), Visual Studio with Desktop C++ + CMake + Ninja, Git.

```powershell
# 1. Build and cache PJSIP 2.18 + materialsip_core.dll (uses all CPU cores)
powershell -ExecutionPolicy Bypass -File .\scripts\build_native.ps1

# 2. Verify and build release
flutter analyze
flutter test
flutter build windows --release
```

### Linux

```bash
# Universal portable archive (.tar.zst + .sha256)
./scripts/build_tarball.sh

# Debian / Ubuntu .deb
./scripts/build_deb.sh
sudo apt install ./dist/materialsip_*.deb

# Arch Linux .pkg.tar.zst
./scripts/build_arch.sh
sudo pacman -U ./dist/materialsip-*.pkg.tar.zst

# Nix / NixOS
nix build
nix run
```

### Android (split-ABI signed APK)

```powershell
# 1. Generate a local release keystore and android/key.properties (ignored by Git)
powershell -ExecutionPolicy Bypass -File .\scripts\create_android_keystore.ps1

# 2. Build signed arm64-v8a, armeabi-v7a, and x86_64 APKs into dist/
powershell -ExecutionPolicy Bypass -File .\scripts\build_apk.ps1
```

## Documentation

- [docs/BUILDING.md](docs/BUILDING.md): full prerequisites, build flags, packaging options, and Android signing details.
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): application architecture, C-ABI bridge contract, audio routing, and storage design.
- [docs/SIP_CONFIGURATION.md](docs/SIP_CONFIGURATION.md): configuring SIP accounts, TLS/SRTP, codecs, audio devices, and PJSIP diagnostics.

## License

MaterialSIP is licensed under the [GNU General Public License v2.0 or later](LICENSE) (`GPL-2.0-or-later`), matching the licensing of PJSIP.
