# MaterialSIP

Современный десктопный SIP-софтфон для Windows и Linux с интерфейсом **Material Design 3 / Material You (M3 Expressive)** по функциональному образцу **MicroSIP 3.23.11**.

## Возможности
- **Ядро телефонии:** нативный **PJSIP 2.18 (`pjsua2`)** через `materialsip_core` (`materialsip_core.dll` на Windows / `libmaterialsip_core.so` на Linux) по Dart FFI с TLS (Windows Schannel / OpenSSL), SRTP, STUN/ICE, WASAPI / ALSA / PipeWire и аудиокодеками Opus/PCMA/PCMU/G.722 + встроенный **Demo-симулятор** для проверки всех сценариев без АТС.
- **Управление вызовами:** исходящие и входящие звонки, мульти-линии, DTMF-клавиатура, удержание/возобновление, слепой и сопровождаемый перевод (Blind & Attended Transfer), конференция (объединение и разделение линий), запись разговоров.
- **Мультиаккаунты и безопасность:** хранение аккаунтов, истории вызовов и контактов в локальной SQLite БД; на Windows пароли SIP-аккаунтов шифруются через **Windows DPAPI** (`CryptProtectData`), на Linux доступ к БД ограничен правами `0700`/`0600`.
- **Material You / M3 Expressive:** динамическая палитра из системного акцента (или ручной выбор цвета), светлая и тёмная тема, варианты схемы (`Expressive`, `Vibrant`, `Tonal`, `Fidelity`), морфинг форм кнопок и адаптивный интерфейс (`Compact < 600` / `Medium 600–839` / `Expanded ≥ 840`).
- **Интеграция с ОС:** на Windows — системный трей со сменой иконки по SIP-статусу и отдельное `always-on-top` окно входящего звонка; на Linux — GTK3-раннер, `.desktop`-интеграция (`sip:`/`sips:`/`tel:`) и AppStream метаданные.
- **Локализация:** русский (`ru`), английский (`en`), латышский (`lv`) — автоопределение по системе и ручное переключение.

## Сборка под Windows (многопоточная)

Требования: Flutter 3.50+, Visual Studio (Desktop C++ + CMake + Ninja), Git.

### 1. Однократная сборка нативного ядра PJSIP (`materialsip_core.dll`)
Собирается на всех доступных потоках CPU (`CMake + Ninja`) и кэшируется в `native/prebuilt/windows-x64/materialsip_core.dll`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build_native.ps1
```

### 2. Сборка и запуск Flutter-приложения

```powershell
flutter analyze
flutter test
flutter build windows --release
```

## Сборка под Linux

### Универсальный портативный архив (`.tar.zst`)

Подходит для публикации в GitHub Releases и запуска на любом Linux-дистрибутиве без пакетного менеджера (PJSIP 2.18 собирается статически и кладётся внутрь архива):

```bash
./scripts/build_tarball.sh                   # -> dist/materialsip-1.0.0-linux-<arch>.tar.zst (+ .sha256)
./scripts/build_tarball.sh --format gz       # альтернативно .tar.gz (или --format xz)
```

Запуск и опциональная установка в меню приложений:

```bash
tar --zstd -xf dist/materialsip-1.0.0-linux-*.tar.zst
./materialsip-1.0.0-linux-*/materialsip      # прямой портативный запуск
./materialsip-1.0.0-linux-*/install.sh       # установка в ~/.local (или sudo ./install.sh --prefix /usr/local)
```

### Debian / Ubuntu / Mint / Kali (`.deb`)

Зависимости сборки:

```bash
sudo apt install -y build-essential clang cmake ninja-build pkg-config git dpkg-dev \
  libgtk-3-dev liblzma-dev libstdc++-12-dev libsqlite3-dev libssl-dev \
  libasound2-dev libpulse-dev libopus-dev
```

Сборка (PJSIP 2.18 собирается статически и кэшируется в `native/prebuilt/linux-<arch>/`):

```bash
./scripts/build_deb.sh
sudo apt install ./dist/materialsip_*.deb
```

Если хотите линковаться против системного `libpjproject-dev`:

```bash
sudo apt install -y libpjproject-dev
./scripts/build_deb.sh --system-pjsip
```

### Arch Linux (`.pkg.tar.zst`)

Зависимости сборки:

```bash
sudo pacman -S --needed base-devel clang cmake ninja pkgconf git gtk3 sqlite \
  pjproject openssl alsa-lib libpulse opus libepoxy fontconfig hicolor-icon-theme
```

(Также требуется `flutter` в `PATH` или `/opt/flutter/bin`, например из AUR `flutter-bin`.)

Сборка `.pkg.tar.zst` из текущего дерева репозитория:

```bash
./scripts/build_arch.sh
sudo pacman -U ./dist/materialsip-*.pkg.tar.zst
```

Или напрямую через `makepkg` в каталоге `packaging/arch/` (используется `PKGEXT='.pkg.tar.zst'`).

### Nix / NixOS (`flake.nix`)

В корне репозитория настроен flake (`flake.nix` + `nix/materialsip-core.nix` + `nix/package.nix`) для `x86_64-linux` и `aarch64-linux`:

```bash
# Сборка пакета (результат в ./result/bin/materialsip)
nix build

# Прямой запуск
nix run

# Среда разработки (Flutter, CMake, Ninja, GTK3, PJSIP, SQLite, dpkg)
nix develop
```

В NixOS можно подключить `overlays.default` из flake и добавить `pkgs.materialsip` в `environment.systemPackages`.

## Сборка под Android (`.apk` со сплитом по ABI)

Требования: Flutter 3.50+, Android SDK (API 36), JDK 17/21.

### 1. Подпись релизных сборок (локально, вне Git)
Конфиг подписи читается из `android/key.properties` (игнорируется Git; шаблон — `android/key.properties.example`) либо из переменных окружения `MATERIALSIP_KEYSTORE_PATH`, `MATERIALSIP_KEYSTORE_PASSWORD`, `MATERIALSIP_KEY_ALIAS`, `MATERIALSIP_KEY_PASSWORD`.

Создать новый локальный keystore (`android/keystore/release.jks`) и `android/key.properties`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\create_android_keystore.ps1
```

### 2. Сборка подписанных APK со сплитом по ABI (`arm64-v8a`, `armeabi-v7a`, `x86_64`)

```powershell
# Windows:
powershell -ExecutionPolicy Bypass -File .\scripts\build_apk.ps1

# Linux / macOS:
./scripts/build_apk.sh
```

Итоговые файлы (`materialsip-1.0.0-android-arm64-v8a.apk`, `armeabi-v7a`, `x86_64` и `.sha256`) складываются в `dist/`.
Также поддерживаются `-Universal` / `--universal` и `-AppBundle` / `--aab`.
Нативные библиотеки PJSIP под Android (`libmaterialsip_core.so`) при размещении в `native/prebuilt/android/<abi>/` автоматически включаются Gradle в соответствующий ABI-пакет.

