#include "desktop_bridge.h"

#include <dwmapi.h>
#include <mmsystem.h>

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <vector>

#include "resource.h"

namespace {

constexpr UINT kTrayCallbackMsg = WM_APP + 42;
constexpr UINT kTrayIconId = 1001;
constexpr UINT kCmdTrayShow = 2001;
constexpr UINT kCmdTraySimulate = 2002;
constexpr UINT kCmdTrayExit = 2003;

// Windows 10 1903+ / Windows 11 undocumented uxtheme ordinals for native
// dark/light Win32 popup context menus.
enum class PreferredAppMode : int {
  kDefault = 0,
  kAllowDark = 1,
  kForceDark = 2,
  kForceLight = 3,
};

using SetPreferredAppModeFn = PreferredAppMode(WINAPI*)(PreferredAppMode);
using FlushMenuThemesFn = void(WINAPI*)();

void ApplyWin32MenuTheme(bool use_dark) {
  static HMODULE uxtheme = ::LoadLibraryW(L"uxtheme.dll");
  if (uxtheme == nullptr) {
    return;
  }
  static auto set_preferred_app_mode =
      reinterpret_cast<SetPreferredAppModeFn>(
          ::GetProcAddress(uxtheme, MAKEINTRESOURCEA(135)));
  static auto flush_menu_themes = reinterpret_cast<FlushMenuThemesFn>(
      ::GetProcAddress(uxtheme, MAKEINTRESOURCEA(136)));
  if (set_preferred_app_mode != nullptr) {
    set_preferred_app_mode(use_dark ? PreferredAppMode::kForceDark
                                    : PreferredAppMode::kForceLight);
  }
  if (flush_menu_themes != nullptr) {
    flush_menu_themes();
  }
}

std::string GetStringArg(const flutter::EncodableMap& map, const char* key,
                         const std::string& fallback = "") {
  const auto it = map.find(flutter::EncodableValue(key));
  if (it != map.end()) {
    if (const auto* s = std::get_if<std::string>(&it->second)) {
      return *s;
    }
  }
  return fallback;
}

bool GetBoolArg(const flutter::EncodableMap& map, const char* key,
                bool fallback) {
  const auto it = map.find(flutter::EncodableValue(key));
  if (it != map.end()) {
    if (const auto* b = std::get_if<bool>(&it->second)) {
      return *b;
    }
  }
  return fallback;
}

int GetIntArg(const flutter::EncodableMap& map, const char* key, int fallback) {
  const auto it = map.find(flutter::EncodableValue(key));
  if (it != map.end()) {
    if (const auto* i32 = std::get_if<int32_t>(&it->second)) {
      return *i32;
    }
    if (const auto* i64 = std::get_if<int64_t>(&it->second)) {
      return static_cast<int>(*i64);
    }
  }
  return fallback;
}

uint32_t GetUint32Arg(const flutter::EncodableMap& map, const char* key,
                      uint32_t fallback) {
  const auto it = map.find(flutter::EncodableValue(key));
  if (it != map.end()) {
    if (const auto* i32 = std::get_if<int32_t>(&it->second)) {
      return static_cast<uint32_t>(*i32);
    }
    if (const auto* i64 = std::get_if<int64_t>(&it->second)) {
      return static_cast<uint32_t>(*i64);
    }
  }
  return fallback;
}

std::wstring GetExecutableDir() {
  std::wstring buf(MAX_PATH, L'\0');
  const DWORD len = ::GetModuleFileNameW(nullptr, buf.data(), MAX_PATH);
  buf.resize(len);
  const size_t slash = buf.find_last_of(L"\\/");
  return slash == std::wstring::npos ? L"." : buf.substr(0, slash);
}

}  // namespace

DesktopBridge::DesktopBridge(HWND main_hwnd, flutter::FlutterEngine* engine)
    : main_hwnd_(main_hwnd) {
  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      engine->messenger(), "com.materialsip/desktop",
      &flutter::StandardMethodCodec::GetInstance());

  channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) { HandleMethodCall(call, std::move(result)); });

  incoming_popup_ = std::make_unique<IncomingCallPopup>(
      [this](const std::string& call_id, const std::string& action) {
        if (!channel_) {
          return;
        }
        flutter::EncodableMap args;
        args[flutter::EncodableValue("callId")] =
            flutter::EncodableValue(call_id);
        args[flutter::EncodableValue("action")] =
            flutter::EncodableValue(action);
        channel_->InvokeMethod(
            "incomingAction",
            std::make_unique<flutter::EncodableValue>(args));
      });

  EnsureTrayCreated();
  ApplyThemeToWindowAndMenus();
}

DesktopBridge::~DesktopBridge() {
  if (incoming_popup_) {
    incoming_popup_->Hide();
    incoming_popup_.reset();
  }
  RemoveTray();
}

std::wstring DesktopBridge::Utf8ToWide(const std::string& utf8) {
  if (utf8.empty()) {
    return L"";
  }
  const int needed = ::MultiByteToWideChar(
      CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()), nullptr, 0);
  if (needed <= 0) {
    return L"";
  }
  std::wstring wide(static_cast<size_t>(needed), L'\0');
  ::MultiByteToWideChar(CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()),
                        wide.data(), needed);
  return wide;
}

HICON DesktopBridge::LoadStatusIcon(const std::string& status) {
  std::wstring filename = L"tray_offline.ico";
  if (status == "online") {
    filename = L"tray_online.ico";
  } else if (status == "calling") {
    filename = L"tray_calling.ico";
  } else if (status == "error") {
    filename = L"tray_error.ico";
  }

  const std::wstring icon_path =
      GetExecutableDir() + L"\\data\\flutter_assets\\assets\\icons\\" +
      filename;
  HICON loaded = static_cast<HICON>(
      ::LoadImageW(nullptr, icon_path.c_str(), IMAGE_ICON, 32, 32,
                   LR_LOADFROMFILE));
  if (loaded != nullptr) {
    owns_tray_icon_ = true;
    return loaded;
  }

  owns_tray_icon_ = false;
  return ::LoadIconW(::GetModuleHandleW(nullptr),
                     MAKEINTRESOURCEW(IDI_APP_ICON));
}

void DesktopBridge::EnsureTrayCreated() {
  if (tray_created_ || main_hwnd_ == nullptr) {
    return;
  }
  tray_data_ = {};
  tray_data_.cbSize = sizeof(NOTIFYICONDATAW);
  tray_data_.hWnd = main_hwnd_;
  tray_data_.uID = kTrayIconId;
  tray_data_.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP;
  tray_data_.uCallbackMessage = kTrayCallbackMsg;
  current_tray_icon_ = LoadStatusIcon("offline");
  current_tray_status_ = "offline";
  tray_data_.hIcon = current_tray_icon_;
  wcsncpy_s(tray_data_.szTip, L"MaterialSIP", _TRUNCATE);
  tray_created_ = ::Shell_NotifyIconW(NIM_ADD, &tray_data_) != FALSE;
}

void DesktopBridge::RemoveTray() {
  if (tray_created_) {
    ::Shell_NotifyIconW(NIM_DELETE, &tray_data_);
    tray_created_ = false;
  }
  if (owns_tray_icon_ && current_tray_icon_ != nullptr) {
    ::DestroyIcon(current_tray_icon_);
    current_tray_icon_ = nullptr;
    owns_tray_icon_ = false;
  }
}

void DesktopBridge::UpdateTrayIcon(const std::string& status,
                                   const std::wstring& tooltip) {
  EnsureTrayCreated();
  if (!tray_created_) {
    return;
  }
  if (status != current_tray_status_) {
    if (owns_tray_icon_ && current_tray_icon_ != nullptr) {
      ::DestroyIcon(current_tray_icon_);
      current_tray_icon_ = nullptr;
      owns_tray_icon_ = false;
    }
    current_tray_icon_ = LoadStatusIcon(status);
    current_tray_status_ = status;
    tray_data_.hIcon = current_tray_icon_;
  }
  wcsncpy_s(tray_data_.szTip, tooltip.c_str(), _TRUNCATE);
  tray_data_.uFlags = NIF_ICON | NIF_TIP;
  ::Shell_NotifyIconW(NIM_MODIFY, &tray_data_);
}

bool DesktopBridge::IsSystemDarkMode() {
  DWORD value = 1;  // 1 = Light, 0 = Dark
  DWORD size = sizeof(value);
  const LONG status = ::RegGetValueW(
      HKEY_CURRENT_USER,
      L"Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize",
      L"AppsUseLightTheme", RRF_RT_REG_DWORD, nullptr, &value, &size);
  if (status != ERROR_SUCCESS) {
    return false;
  }
  return value == 0;
}

void DesktopBridge::ApplyThemeToWindowAndMenus() {
  const bool use_dark =
      follow_system_theme_ ? IsSystemDarkMode() : explicit_dark_mode_;
  ApplyWin32MenuTheme(use_dark);
  if (main_hwnd_ != nullptr) {
    const BOOL dark_attr = use_dark ? TRUE : FALSE;
    // DWMWA_USE_IMMERSIVE_DARK_MODE is 20 on Windows 10 20H1+ / 11 (19 earlier).
    if (FAILED(::DwmSetWindowAttribute(main_hwnd_, 20, &dark_attr,
                                       sizeof(dark_attr)))) {
      ::DwmSetWindowAttribute(main_hwnd_, 19, &dark_attr, sizeof(dark_attr));
    }
  }
}

void DesktopBridge::ShowTrayContextMenu() {
  // Always sync popup menu colors with the current system/app theme right before opening.
  ApplyThemeToWindowAndMenus();

  HMENU menu = ::CreatePopupMenu();
  if (menu == nullptr) {
    return;
  }
  ::AppendMenuW(menu, MF_STRING, kCmdTrayShow, menu_show_label_.c_str());
  if (menu_show_simulate_) {
    ::AppendMenuW(menu, MF_STRING, kCmdTraySimulate,
                  menu_simulate_label_.c_str());
  }
  ::AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  ::AppendMenuW(menu, MF_STRING, kCmdTrayExit, menu_exit_label_.c_str());

  POINT cursor{};
  ::GetCursorPos(&cursor);
  ::SetForegroundWindow(main_hwnd_);
  const UINT cmd = static_cast<UINT>(::TrackPopupMenu(
      menu, TPM_RETURNCMD | TPM_RIGHTBUTTON | TPM_NONOTIFY, cursor.x, cursor.y,
      0, main_hwnd_, nullptr));
  ::DestroyMenu(menu);

  if (cmd == kCmdTrayShow) {
    ShowMainWindow();
  } else if (cmd == kCmdTraySimulate) {
    if (channel_) {
      channel_->InvokeMethod("traySimulateIncoming", nullptr);
    }
  } else if (cmd == kCmdTrayExit) {
    QuitApplication();
  }
}

void DesktopBridge::ShowMainWindow() {
  if (main_hwnd_ == nullptr) {
    return;
  }
  if (::IsIconic(main_hwnd_)) {
    ::ShowWindow(main_hwnd_, SW_RESTORE);
  } else {
    ::ShowWindow(main_hwnd_, SW_SHOW);
  }
  ::SetForegroundWindow(main_hwnd_);
}

void DesktopBridge::QuitApplication() {
  quitting_ = true;
  if (incoming_popup_) {
    incoming_popup_->Hide();
  }
  RemoveTray();
  if (main_hwnd_ != nullptr) {
    ::PostMessageW(main_hwnd_, WM_CLOSE, 0, 0);
  }
}

void DesktopBridge::PlayDtmfTone(const std::string& digit, double volume) {
  if (digit.empty()) {
    return;
  }
  double f1 = 0.0;
  double f2 = 0.0;
  switch (digit[0]) {
    case '1': f1 = 697.0; f2 = 1209.0; break;
    case '2': f1 = 697.0; f2 = 1336.0; break;
    case '3': f1 = 697.0; f2 = 1477.0; break;
    case '4': f1 = 770.0; f2 = 1209.0; break;
    case '5': f1 = 770.0; f2 = 1336.0; break;
    case '6': f1 = 770.0; f2 = 1477.0; break;
    case '7': f1 = 852.0; f2 = 1209.0; break;
    case '8': f1 = 852.0; f2 = 1336.0; break;
    case '9': f1 = 852.0; f2 = 1477.0; break;
    case '*': f1 = 941.0; f2 = 1209.0; break;
    case '0': f1 = 941.0; f2 = 1336.0; break;
    case '#': f1 = 941.0; f2 = 1477.0; break;
    default: return;
  }

  constexpr uint32_t kSampleRate = 16000;
  constexpr uint32_t kDurationMs = 110;
  constexpr uint32_t kNumSamples = (kSampleRate * kDurationMs) / 1000;
  constexpr uint32_t kDataSize = kNumSamples * 2;
  constexpr double kPi2 = 6.28318530717958647692;
  const double amp = std::clamp(volume, 0.0, 1.0) * 0.22 * 32767.0;

  // Stop any currently playing memory sound before replacing buffer.
  ::PlaySoundW(nullptr, nullptr, 0);
  dtmf_wav_buffer_.assign(44 + kDataSize, 0);

  auto write_u32 = [&](size_t off, uint32_t v) {
    dtmf_wav_buffer_[off] = static_cast<uint8_t>(v & 0xFF);
    dtmf_wav_buffer_[off + 1] = static_cast<uint8_t>((v >> 8) & 0xFF);
    dtmf_wav_buffer_[off + 2] = static_cast<uint8_t>((v >> 16) & 0xFF);
    dtmf_wav_buffer_[off + 3] = static_cast<uint8_t>((v >> 24) & 0xFF);
  };
  auto write_u16 = [&](size_t off, uint16_t v) {
    dtmf_wav_buffer_[off] = static_cast<uint8_t>(v & 0xFF);
    dtmf_wav_buffer_[off + 1] = static_cast<uint8_t>((v >> 8) & 0xFF);
  };

  std::memcpy(dtmf_wav_buffer_.data(), "RIFF", 4);
  write_u32(4, 36 + kDataSize);
  std::memcpy(dtmf_wav_buffer_.data() + 8, "WAVEfmt ", 8);
  write_u32(16, 16);
  write_u16(20, 1);  // PCM
  write_u16(22, 1);  // Mono
  write_u32(24, kSampleRate);
  write_u32(28, kSampleRate * 2);
  write_u16(32, 2);
  write_u16(34, 16);
  std::memcpy(dtmf_wav_buffer_.data() + 36, "data", 4);
  write_u32(40, kDataSize);

  const uint32_t fade_samples = (kSampleRate * 8) / 1000;
  for (uint32_t i = 0; i < kNumSamples; ++i) {
    double env = 1.0;
    if (i < fade_samples) {
      env = static_cast<double>(i) / static_cast<double>(fade_samples);
    } else if (i > kNumSamples - fade_samples) {
      env = static_cast<double>(kNumSamples - i) /
            static_cast<double>(fade_samples);
    }
    const double t = static_cast<double>(i) / static_cast<double>(kSampleRate);
    const double s =
        0.5 * (std::sin(kPi2 * f1 * t) + std::sin(kPi2 * f2 * t)) * amp * env;
    const auto sample =
        static_cast<int16_t>(std::clamp(s, -32767.0, 32767.0));
    write_u16(44 + i * 2, static_cast<uint16_t>(sample));
  }

  ::PlaySoundW(reinterpret_cast<LPCWSTR>(dtmf_wav_buffer_.data()), nullptr,
               SND_MEMORY | SND_ASYNC | SND_NODEFAULT);
}

void DesktopBridge::PlayHangupTone(double volume) {
  // Matches MicroSIP's classic 1200 Hz, 200 ms hangup beep with smooth fade.
  constexpr uint32_t kSampleRate = 16000;
  constexpr uint32_t kDurationMs = 200;
  constexpr uint32_t kNumSamples = (kSampleRate * kDurationMs) / 1000;
  constexpr uint32_t kDataSize = kNumSamples * 2;
  constexpr double kPi2 = 6.28318530717958647692;
  constexpr double kFreqHz = 1200.0;
  const double amp = std::clamp(volume, 0.0, 1.0) * 0.14 * 32767.0;

  ::PlaySoundW(nullptr, nullptr, 0);
  dtmf_wav_buffer_.assign(44 + kDataSize, 0);

  auto write_u32 = [&](size_t off, uint32_t v) {
    dtmf_wav_buffer_[off] = static_cast<uint8_t>(v & 0xFF);
    dtmf_wav_buffer_[off + 1] = static_cast<uint8_t>((v >> 8) & 0xFF);
    dtmf_wav_buffer_[off + 2] = static_cast<uint8_t>((v >> 16) & 0xFF);
    dtmf_wav_buffer_[off + 3] = static_cast<uint8_t>((v >> 24) & 0xFF);
  };
  auto write_u16 = [&](size_t off, uint16_t v) {
    dtmf_wav_buffer_[off] = static_cast<uint8_t>(v & 0xFF);
    dtmf_wav_buffer_[off + 1] = static_cast<uint8_t>((v >> 8) & 0xFF);
  };

  std::memcpy(dtmf_wav_buffer_.data(), "RIFF", 4);
  write_u32(4, 36 + kDataSize);
  std::memcpy(dtmf_wav_buffer_.data() + 8, "WAVEfmt ", 8);
  write_u32(16, 16);
  write_u16(20, 1);  // PCM
  write_u16(22, 1);  // Mono
  write_u32(24, kSampleRate);
  write_u32(28, kSampleRate * 2);
  write_u16(32, 2);
  write_u16(34, 16);
  std::memcpy(dtmf_wav_buffer_.data() + 36, "data", 4);
  write_u32(40, kDataSize);

  const uint32_t fade_samples = (kSampleRate * 8) / 1000;
  for (uint32_t i = 0; i < kNumSamples; ++i) {
    double env = 1.0;
    if (i < fade_samples) {
      env = static_cast<double>(i) / static_cast<double>(fade_samples);
    } else if (i > kNumSamples - fade_samples) {
      env = static_cast<double>(kNumSamples - i) /
            static_cast<double>(fade_samples);
    }
    const double t = static_cast<double>(i) / static_cast<double>(kSampleRate);
    const double s = std::sin(kPi2 * kFreqHz * t) * amp * env;
    const auto sample =
        static_cast<int16_t>(std::clamp(s, -32767.0, 32767.0));
    write_u16(44 + i * 2, static_cast<uint16_t>(sample));
  }

  ::PlaySoundW(reinterpret_cast<LPCWSTR>(dtmf_wav_buffer_.data()), nullptr,
               SND_MEMORY | SND_ASYNC | SND_NODEFAULT);
}

void DesktopBridge::HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  const auto* args =
      std::get_if<flutter::EncodableMap>(call.arguments());

  if (call.method_name() == "configureWindow") {
    if (args != nullptr) {
      minimize_to_tray_ = GetBoolArg(*args, "minimizeToTray", minimize_to_tray_);
      always_on_top_ = GetBoolArg(*args, "alwaysOnTop", always_on_top_);
      min_width_logical_ = GetIntArg(*args, "minWidth", min_width_logical_);
      min_height_logical_ = GetIntArg(*args, "minHeight", min_height_logical_);
      follow_system_theme_ =
          GetBoolArg(*args, "followSystemTheme", follow_system_theme_);
      explicit_dark_mode_ = GetBoolArg(*args, "isDark", explicit_dark_mode_);
      if (main_hwnd_ != nullptr) {
        ::SetWindowPos(main_hwnd_,
                       always_on_top_ ? HWND_TOPMOST : HWND_NOTOPMOST, 0, 0, 0,
                       0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
      }
      ApplyThemeToWindowAndMenus();
    }
    result->Success();
    return;
  }

  if (call.method_name() == "updateTray") {
    if (args != nullptr) {
      const std::string status = GetStringArg(*args, "status", "offline");
      const std::wstring tooltip =
          Utf8ToWide(GetStringArg(*args, "tooltip", "MaterialSIP"));
      menu_show_label_ =
          Utf8ToWide(GetStringArg(*args, "showLabel", "Open MaterialSIP"));
      menu_simulate_label_ = Utf8ToWide(
          GetStringArg(*args, "simulateLabel", "Simulate incoming call"));
      menu_exit_label_ = Utf8ToWide(GetStringArg(*args, "exitLabel", "Quit"));
      menu_show_simulate_ = GetBoolArg(*args, "showSimulate", false);
      follow_system_theme_ =
          GetBoolArg(*args, "followSystemTheme", follow_system_theme_);
      explicit_dark_mode_ = GetBoolArg(*args, "isDark", explicit_dark_mode_);
      ApplyThemeToWindowAndMenus();
      UpdateTrayIcon(status, tooltip);
    }
    result->Success();
    return;
  }

  if (call.method_name() == "showIncomingPopup") {
    if (args != nullptr && incoming_popup_) {
      IncomingCallPopupData data;
      data.call_id = GetStringArg(*args, "callId");
      data.subtitle = Utf8ToWide(GetStringArg(*args, "subtitle"));
      data.caller_name = Utf8ToWide(GetStringArg(*args, "callerName"));
      data.caller_number = Utf8ToWide(GetStringArg(*args, "callerNumber"));
      data.answer_label = Utf8ToWide(GetStringArg(*args, "answerLabel", "Answer"));
      data.decline_label =
          Utf8ToWide(GetStringArg(*args, "declineLabel", "Decline"));
      data.ignore_label = Utf8ToWide(GetStringArg(*args, "ignoreLabel", "Ignore"));
      data.surface_argb =
          GetUint32Arg(*args, "surfaceColor", data.surface_argb);
      data.border_argb = GetUint32Arg(*args, "borderColor", data.border_argb);
      data.on_surface_argb =
          GetUint32Arg(*args, "onSurfaceColor", data.on_surface_argb);
      data.on_surface_variant_argb = GetUint32Arg(
          *args, "onSurfaceVariantColor", data.on_surface_variant_argb);
      data.avatar_bg_argb =
          GetUint32Arg(*args, "avatarBgColor", data.avatar_bg_argb);
      data.avatar_fg_argb =
          GetUint32Arg(*args, "avatarFgColor", data.avatar_fg_argb);
      data.accept_bg_argb =
          GetUint32Arg(*args, "acceptBgColor", data.accept_bg_argb);
      data.accept_fg_argb =
          GetUint32Arg(*args, "acceptFgColor", data.accept_fg_argb);
      data.decline_bg_argb =
          GetUint32Arg(*args, "declineBgColor", data.decline_bg_argb);
      data.decline_fg_argb =
          GetUint32Arg(*args, "declineFgColor", data.decline_fg_argb);
      incoming_popup_->Show(data);
    }
    result->Success();
    return;
  }

  if (call.method_name() == "hideIncomingPopup") {
    if (incoming_popup_) {
      incoming_popup_->Hide();
    }
    result->Success();
    return;
  }

  if (call.method_name() == "showMainWindow") {
    ShowMainWindow();
    result->Success();
    return;
  }

  if (call.method_name() == "playDtmfTone") {
    if (args != nullptr) {
      const std::string digit = GetStringArg(*args, "digit");
      double vol = 0.85;
      const auto it = args->find(flutter::EncodableValue("volume"));
      if (it != args->end()) {
        if (const auto* d = std::get_if<double>(&it->second)) {
          vol = *d;
        }
      }
      PlayDtmfTone(digit, vol);
    }
    result->Success();
    return;
  }

  if (call.method_name() == "playHangupTone") {
    double vol = 0.85;
    if (args != nullptr) {
      const auto it = args->find(flutter::EncodableValue("volume"));
      if (it != args->end()) {
        if (const auto* d = std::get_if<double>(&it->second)) {
          vol = *d;
        }
      }
    }
    PlayHangupTone(vol);
    result->Success();
    return;
  }

  if (call.method_name() == "quitApp") {
    QuitApplication();
    result->Success();
    return;
  }

  result->NotImplemented();
}

std::optional<LRESULT> DesktopBridge::HandleWindowMessage(HWND hwnd,
                                                          UINT message,
                                                          WPARAM wparam,
                                                          LPARAM lparam) {
  switch (message) {
    case WM_GETMINMAXINFO: {
      auto* mmi = reinterpret_cast<MINMAXINFO*>(lparam);
      const UINT dpi = ::GetDpiForWindow(hwnd);
      const double scale = static_cast<double>(dpi) / 96.0;
      mmi->ptMinTrackSize.x = static_cast<LONG>(min_width_logical_ * scale);
      mmi->ptMinTrackSize.y = static_cast<LONG>(min_height_logical_ * scale);
      return 0;
    }
    case WM_SETTINGCHANGE: {
      if (lparam != 0 &&
          wcscmp(reinterpret_cast<LPCWSTR>(lparam), L"ImmersiveColorSet") == 0) {
        ApplyThemeToWindowAndMenus();
      }
      return std::nullopt;
    }
    case WM_CLOSE: {
      if (minimize_to_tray_ && !quitting_ && tray_created_) {
        ::ShowWindow(hwnd, SW_HIDE);
        return 0;
      }
      return std::nullopt;
    }
    case kTrayCallbackMsg: {
      const UINT event = LOWORD(lparam);
      if (event == WM_LBUTTONUP || event == WM_LBUTTONDBLCLK) {
        ShowMainWindow();
      } else if (event == WM_RBUTTONUP || event == WM_CONTEXTMENU) {
        ShowTrayContextMenu();
      }
      return 0;
    }
    default:
      return std::nullopt;
  }
}
