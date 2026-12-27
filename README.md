# MaterialSIP

Современный десктопный SIP-софтфон для Windows с интерфейсом **Material Design 3 / Material You (M3 Expressive)** по функциональному образцу **MicroSIP 3.23.11**.

## Возможности (MVP)
- **Ядро телефонии:** нативный **PJSIP 2.18 (`pjsua2`)** через `materialsip_core.dll` (Dart FFI) с Windows Schannel TLS, SRTP, STUN/ICE, WASAPI и аудиокодеками Opus/PCMA/PCMU/G.722 + встроенный **Demo-симулятор** для проверки всех сценариев без АТС.
- **Управление вызовами:** исходящие и входящие звонки, мульти-линии, DTMF-клавиатура, удержание/возобновление, слепой и сопровождаемый перевод (Blind & Attended Transfer), конференция (объединение и разделение линий), запись разговоров (WAV/MP3).
- **Мультиаккаунты и безопасность:** хранение аккаунтов, истории вызовов и контактов в локальной SQLite БД; пароли SIP-аккаунтов шифруются через **Windows DPAPI** (`CryptProtectData`).
- **Material You / M3 Expressive:** динамическая палитра из системного акцента Windows (или ручной выбор цвета), светлая и тёмная тема, варианты схемы (`Expressive`, `Vibrant`, `Tonal`, `Fidelity`), морфинг форм кнопок и адаптивный интерфейс (`Compact < 600` / `Medium 600–839` / `Expanded ≥ 840`).
- **Интеграция с Windows:** системный трей со сменой иконки по SIP-статусу и сворачиванием при закрытии + отдельное компактное `always-on-top` окно входящего звонка в цветах текущей темы.
- **Локализация:** русский (`ru`), английский (`en`), латышский (`lv`) — автоопределение по системе и ручное переключение.

## Сборка под Windows (многопоточная)

Требования: Flutter 3.50+, Visual Studio (Desktop C++ + CMake + Ninja), Git.

### 1. Однократная сборка нативного ядра PJSIP (`materialsip_core.dll`)
Собирается на всех доступных потоках CPU (`CMake + Ninja`) и кэшируется в `native/prebuilt/windows-x64/materialsip_core.dll` (при последующих `flutter run` / `flutter build` PJSIP не пересобирается):

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build_native.ps1
```

### 2. Сборка и запуск Flutter-приложения
В `windows/CMakeLists.txt` включён `/MP` для многопоточной компиляции C++-раннера:

```powershell
flutter analyze
flutter test
flutter build windows --release
```

Или запуск в режиме разработки с Hot Reload:

```powershell
flutter run -d windows
```
