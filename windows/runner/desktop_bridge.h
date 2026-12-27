#ifndef RUNNER_DESKTOP_BRIDGE_H_
#define RUNNER_DESKTOP_BRIDGE_H_

#include <flutter/flutter_engine.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <shellapi.h>
#include <windows.h>

#include <memory>
#include <optional>
#include <string>

#include "incoming_call_popup.h"

// Lightweight Win32 bridge providing system tray icon/menu, minimize-to-tray,
// always-on-top, minimum window bounds, and the standalone IncomingCallPopup.
class DesktopBridge {
 public:
  DesktopBridge(HWND main_hwnd, flutter::FlutterEngine* engine);
  ~DesktopBridge();

  // Handles window messages intercepted by FlutterWindow::MessageHandler.
  std::optional<LRESULT> HandleWindowMessage(HWND hwnd, UINT message,
                                             WPARAM wparam, LPARAM lparam);

 private:
  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  void EnsureTrayCreated();
  void RemoveTray();
  void UpdateTrayIcon(const std::string& status, const std::wstring& tooltip);
  void ApplyThemeToWindowAndMenus();
  static bool IsSystemDarkMode();
  void ShowTrayContextMenu();
  void ShowMainWindow();
  void QuitApplication();
  void PlayDtmfTone(const std::string& digit, double volume);
  void PlayHangupTone(double volume);

  HICON LoadStatusIcon(const std::string& status);
  static std::wstring Utf8ToWide(const std::string& utf8);

  HWND main_hwnd_ = nullptr;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  std::unique_ptr<IncomingCallPopup> incoming_popup_;

  bool minimize_to_tray_ = true;
  bool always_on_top_ = false;
  bool follow_system_theme_ = true;
  bool explicit_dark_mode_ = false;
  bool quitting_ = false;
  int min_width_logical_ = 340;
  int min_height_logical_ = 560;

  bool tray_created_ = false;
  NOTIFYICONDATAW tray_data_{};
  HICON current_tray_icon_ = nullptr;
  bool owns_tray_icon_ = false;
  std::string current_tray_status_;

  std::wstring menu_show_label_ = L"Open MaterialSIP";
  std::wstring menu_simulate_label_ = L"Simulate incoming call";
  std::wstring menu_exit_label_ = L"Quit";
  bool menu_show_simulate_ = false;
  std::vector<uint8_t> dtmf_wav_buffer_;
};

#endif  // RUNNER_DESKTOP_BRIDGE_H_
