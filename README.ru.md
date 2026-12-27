<p align="center">
  <img src="assets/icons/materialsip_1c_dark.png" width="96" height="96" alt="Иконка MaterialSIP" />
</p>

<h1 align="center">MaterialSIP</h1>

<p align="center">
  Десктопный и кроссплатформенный SIP-софтфон в стиле Material Design 3 / Material You на базе Flutter и нативного PJSIP (pjsua2).
  <br />
  <a href="README.md">English version</a> ·
  <a href="docs/BUILDING.md">Сборка</a> ·
  <a href="docs/ARCHITECTURE.md">Архитектура</a> ·
  <a href="docs/SIP_CONFIGURATION.md">Настройка SIP</a>
</p>

MaterialSIP воспроизводит функциональность MicroSIP 3.23.11 в современном адаптивном интерфейсе Material Design 3 (M3 Expressive) поверх нативного ядра PJSIP 2.18 (`pjsua2`), подключённого через Dart FFI.

## Возможности

- **Нативное ядро SIP и медиа:** PJSIP 2.18 (`pjsua2`) через компактный C-ABI мост (`materialsip_core.dll` на Windows, `libmaterialsip_core.so` на Linux) с поддержкой UDP, TCP и TLS (Windows Schannel / OpenSSL), SRTP (SDES optional и mandatory), STUN/ICE, WASAPI / ALSA / PulseAudio / PipeWire и кодеков Opus, PCMA, PCMU, G.722.
- **Встроенный Demo-симулятор:** проверка исходящих и входящих звонков, ошибок регистрации, удержания, перевода, конференций и индикаторов звука без подключения к АТС.
- **Управление вызовами:** мульти-линии, DTMF-клавиатура (с локальными тонами ITU-T и вводом с физической клавиатуры), удержание и возобновление, слепой и сопровождаемый перевод (Blind / Attended Transfer), объединение и разделение конференций, запись звонков (WAV), живые индикаторы уровня микрофона и динамика, сигнал завершения звонка.
- **Аккаунты, история и контакты:** несколько SIP-аккаунтов с переключением активного, журнал звонков с SIP-кодами завершения и контакты с поиском в локальной SQLite БД. На Windows пароли шифруются через DPAPI (`CryptProtectData`), на Linux каталог и файл БД ограничиваются правами `0700`/`0600`.
- **Адаптивный Material You UI:** динамический цвет из акцента Windows DWM (или ручной выбор), светлая/тёмная/системная тема, 4 варианта цветовой схемы (`Expressive`, `Vibrant`, `Tonal`, `Fidelity`), морфинг форм элементов и три брейкпоинта (`Compact < 600 px`, `Medium 600–839 px`, `Expanded ≥ 840 px`, минимальное окно `340×560`).
- **Интеграция с ОС:** на Windows работает нативный Win32-трей со сменой иконки по SIP-статусу, сворачивание в трей, режим поверх окон и отдельное окно входящего звонка в цветах текущей темы. На Linux используется GTK3-раннер, `.desktop` (`sip:`, `sips:`, `tel:`), AppStream metainfo и SVG/PNG-иконки `hicolor`.
- **Локализация:** русский (`ru`), английский (`en`) и латышский (`lv`) языки с автоопределением по системе и ручным переключением в настройках.

## Поддерживаемые платформы и форматы

| Платформа | Формат / результат | Статус нативного PJSIP | Команда сборки |
| :--- | :--- | :--- | :--- |
| Windows x64 | Релизная папка (`materialsip.exe` + `materialsip_core.dll`) | Собран и проверен (Schannel TLS + WASAPI) | `scripts/build_native.ps1`, затем `flutter build windows --release` |
| Linux (универсальный) | Портативный `.tar.zst` (+ `.sha256`, `install.sh`) | Статический PJSIP 2.18 или `--system-pjsip` | `./scripts/build_tarball.sh` |
| Debian / Ubuntu / Mint / Kali | Пакет `.deb` | Статический PJSIP 2.18 или `--system-pjsip` | `./scripts/build_deb.sh` |
| Arch Linux | Пакет `.pkg.tar.zst` (`PKGBUILD`) | Системный `pjproject` | `./scripts/build_arch.sh` |
| Nix / NixOS | Flake (`x86_64-linux`, `aarch64-linux`) | Системный `pkgs.pjsip` | `nix build` / `nix run` |
| Android (API 24+) | Подписанные split-ABI `.apk` (`arm64-v8a`, `armeabi-v7a`, `x86_64`) / `.aab` | База сборки готова (до сборки `libmaterialsip_core.so` под Android NDK работает Demo-режим) | `scripts/build_apk.ps1` или `./scripts/build_apk.sh` |

## Быстрый старт

### Windows

Требования: Flutter 3.50+ (Dart 3.14+), Visual Studio (Desktop C++ + CMake + Ninja), Git.

```powershell
# 1. Однократная многопоточная сборка PJSIP 2.18 + materialsip_core.dll
powershell -ExecutionPolicy Bypass -File .\scripts\build_native.ps1

# 2. Проверка и релизная сборка
flutter analyze
flutter test
flutter build windows --release
```

### Linux

```bash
# Универсальный портативный архив (.tar.zst + .sha256)
./scripts/build_tarball.sh

# Пакет Debian / Ubuntu (.deb)
./scripts/build_deb.sh
sudo apt install ./dist/materialsip_*.deb

# Пакет Arch Linux (.pkg.tar.zst)
./scripts/build_arch.sh
sudo pacman -U ./dist/materialsip-*.pkg.tar.zst

# Nix / NixOS
nix build
nix run
```

### Android (подписанные split-ABI APK)

```powershell
# 1. Создать локальный keystore и android/key.properties (игнорируются Git)
powershell -ExecutionPolicy Bypass -File .\scripts\create_android_keystore.ps1

# 2. Собрать подписанные APK для arm64-v8a, armeabi-v7a и x86_64 в dist/
powershell -ExecutionPolicy Bypass -File .\scripts\build_apk.ps1
```

## Документация

- [docs/BUILDING.md](docs/BUILDING.md): зависимости, флаги скриптов, упаковка и подпись Android.
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): архитектура приложения, C-ABI протокол PJSIP, маршрутизация звука и хранение данных.
- [docs/SIP_CONFIGURATION.md](docs/SIP_CONFIGURATION.md): настройка SIP-аккаунтов, TLS/SRTP, кодеков, аудиоустройств и диагностика по логам PJSIP.

## Лицензия

Проект распространяется под лицензией [GNU General Public License v2.0 or later](LICENSE) (`GPL-2.0-or-later`), совместимой с PJSIP.
