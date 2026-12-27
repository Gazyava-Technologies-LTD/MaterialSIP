#include "desktop_bridge.h"

#include <algorithm>
#include <vector>

#include "resource.h"

namespace {

constexpr UINT kTrayCallbackMsg = WM_APP + 42;
constexpr UINT kTrayIconId = 1001;
constexpr UINT kCmdTrayShow = 2001;
constexpr UINT kCmdTraySimulate = 2002;
constexpr UINT kCmdTrayExit = 2003;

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

void DesktopBridge::ShowTrayContextMenu() {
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
      if (main_hwnd_ != nullptr) {
        ::SetWindowPos(main_hwnd_,
                       always_on_top_ ? HWND_TOPMOST : HWND_NOTOPMOST, 0, 0, 0,
                       0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
      }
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
