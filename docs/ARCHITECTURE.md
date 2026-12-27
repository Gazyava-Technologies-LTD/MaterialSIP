# Architecture

MaterialSIP separates the Flutter UI, reactive state management, local storage, OS desktop integration, and the native PJSIP telephony engine into isolated layers so the UI and tests can run identically against either the live PJSIP bridge or the deterministic in-memory Demo engine.

## High-level overview

```mermaid
flowchart TD
    UI["Flutter UI (Material 3 Expressive)<br/>Dialer · ActiveCall · Incoming · Recents · Contacts · Settings"]
    Ctrl["AppController (ChangeNotifier)"]
    DB["AppDatabase (SQLite FFI)<br/>Windows DPAPI / Unix 0600"]
    Desktop["WindowsDesktopService<br/>MethodChannel com.materialsip/desktop"]
    WinNative["Win32 Runner (C++)<br/>System Tray · IncomingCallPopup · winmm Tones"]
    Engine["SipEngine interface"]
    Pjsip["PjsipFfiEngine (Dart FFI)<br/>NativeCallable listener"]
    Demo["DemoSipEngine<br/>In-memory call & audio simulator"]
    Core["materialsip_core (.dll / .so)<br/>C-ABI + PJSIP 2.18 (pjsua2)"]

    UI --> Ctrl
    Ctrl --> DB
    Ctrl --> Desktop
    Desktop --> WinNative
    Ctrl --> Engine
    Engine --> Pjsip
    Engine --> Demo
    Pjsip --> Core
```

## Directory layout

- `lib/app/`: theme (`theme.dart`), semantic `MaterialSipTokens`, Material 3 Expressive palette generation, and Windows DWM accent reading (`windows_accent.dart`).
- `lib/core/models/`: immutable value objects (`SipAccount`, `CallSession`, `CallLogEntry`, `Contact`, `AudioDevice`, `AppSettings`).
- `lib/core/sip/`: `SipEngine` interface, `PjsipFfiEngine` (Dart FFI bindings), and `DemoSipEngine`.
- `lib/core/storage/`: `AppDatabase` (`sqflite_common_ffi` + `sqlite3`) and `WindowsDpapiCipher` (`crypt32.dll`).
- `lib/core/desktop/`: `WindowsDesktopService` bridging Flutter to the native Win32 runner over `MethodChannel('com.materialsip/desktop')`.
- `lib/features/`: feature views (`shell`, `dialer`, `active_call`, `incoming_call`, `recents`, `contacts`, `settings`, `accounts`, `common`).
- `lib/l10n/`: ARB localization files (`app_ru.arb`, `app_en.arb`, `app_lv.arb`) and generated `AppLocalizations`.
- `native/materialsip_core/`: C/C++ wrapper around `pjsua2` exposing a minimal JSON-over-C-ABI interface plus a standalone C++ smoke test.
- `windows/runner/`: lightweight Win32 shell (`desktop_bridge.cpp`, `incoming_call_popup.cpp`) providing system tray icons, window constraints, DTMF/hangup tones via `winmm.lib`, and the standalone incoming call window without heavy native-hook plugins.
- `linux/`: Flutter GTK3 desktop runner with `410x740` default size, `340x560` minimum geometry hints, and `libmaterialsip_core.so` bundling.
- `android/`: Android Gradle (Kotlin DSL) base with ABI splits, `key.properties` / environment variable signing, VoIP permissions, and adaptive + monochrome Material You icons.
- `packaging/` & `nix/` & `scripts/`: Debian `.deb`, Arch `PKGBUILD`, Nix flake derivations, portable `.tar.zst`, and Android APK scripts.

## Native C-ABI contract (`materialsip_core`)

Defined in `native/materialsip_core/materialsip_core.h`:

```c
typedef void (*msip_event_cb)(const char* json_event);

MSIP_API int32_t msip_init(const char* config_json, msip_event_cb callback);
MSIP_API void    msip_shutdown(void);
MSIP_API int32_t msip_command(const char* json_payload);
MSIP_API char*   msip_list_audio_devices(void);
MSIP_API void    msip_free_string(char* str);
```

### Threading and lifecycle invariants

1. **Callback delivery:** Dart registers an asynchronous `NativeCallable<...>.listener`, allowing PJSIP worker threads and the audio meter thread to invoke `msip_event_cb` safely from any native thread. Every JSON string passed to the callback is heap-allocated and freed by Dart via `msip_free_string`.
2. **Re-entrant PJSIP callbacks:** `pjsua2` can fire `onCallState` and `onRegState` synchronously inside `makeCall`, `hangup`, or `account->create`. `materialsip_core.cpp` uses a `std::recursive_mutex` for engine state, a dedicated `callback_mutex` for callback reads, and `std::shared_ptr<SipCall>` pruned outside callbacks (never `delete this` inside `onCallState`).
3. **Conference bridge volume directions:** In `pjsua2`, `AudioMedia::adjustTxLevel()` adjusts signal going *from the call port into the conference bridge* (remote voice to local speaker), while `adjustRxLevel()` adjusts signal going *from the bridge into the call port* (local mic to remote party).
4. **Live audio level meters:** A background thread polls `pjsua_conf_get_signal_level(0, &tx_lvl, &rx_lvl)` every 60 ms while any call is active and emits `{"type":"audio_levels","input":...,"output":...}` events.

### Outbound commands (`msip_command`)

JSON objects with an `"action"` key:
- Account: `register_account`, `unregister`
- Calls: `make_call`, `answer_call`, `decline_call`, `hangup_call`, `hangup_all`
- In-call controls: `set_mute`, `set_hold`, `send_dtmf`, `blind_transfer`, `attended_transfer`, `merge_conference`, `split_conference`, `start_recording`, `stop_recording`
- Audio and settings: `set_speaker_volume`, `set_mic_volume`, `set_audio_devices`, `update_settings`

### Inbound events (`msip_event_cb`)

- `{"type":"registration","status":"registered|offline|error","code":200,"reason":"OK"}`
- `{"type":"call_state","callId":"0","state":"incoming|dialing|ringing|connecting|active|held|ended|failed",...}`
- `{"type":"audio_levels","input":0.0..1.0,"output":0.0..1.0}`
- `{"type":"error","message":"..."}`

## Local storage and credential protection

`AppDatabase` stores four SQLite tables (`accounts`, `call_log`, `contacts`, `settings`) inside `getApplicationSupportDirectory()/materialsip.db`:
- **Windows:** `accounts.password_enc` is encrypted with `CryptProtectData` (DPAPI, `dpapi:` prefix) scoped to the current Windows user profile.
- **Linux / macOS:** Directory permissions are tightened to `0700` and the SQLite database file to `0600`.
- **Single-active account invariant:** Activating an account runs inside a SQLite transaction that clears `is_active` on all other rows before setting the chosen row.

## Adaptive layout and Material 3 tokens

`MaterialSipTheme` builds a `ColorScheme.fromSeed` palette using `DynamicSchemeVariant` (`expressive`, `vibrant`, `tonalSpot`, `fidelity`) and attaches `MaterialSipTokens` for harmonized telephony colors (`callAccept`, `statusOnline`, `statusWarning`, `recording`) and expressive corner radii.

Window width breakpoints (`AppShell`):
- **Compact (`< 600 px`):** bottom `NavigationBar`, single-pane screens, narrow-width adaptations down to `340x560`.
- **Medium (`600-839 px`):** `NavigationRail`, single-pane content.
- **Expanded (`>= 840 px`):** `NavigationRail` + two-pane layouts (dialpad + supporting audio/demo pane, list-detail for Recents and Contacts).
