#ifndef RUNNER_INCOMING_CALL_POPUP_H_
#define RUNNER_INCOMING_CALL_POPUP_H_

#include <windows.h>

#include <cstdint>
#include <functional>
#include <string>

struct IncomingCallPopupData {
  std::string call_id;
  std::wstring subtitle;
  std::wstring caller_name;
  std::wstring caller_number;
  std::wstring answer_label;
  std::wstring decline_label;
  std::wstring ignore_label;
  uint32_t surface_argb = 0xFF23252A;
  uint32_t border_argb = 0xFF1A73E8;
  uint32_t on_surface_argb = 0xFFE6E1E5;
  uint32_t on_surface_variant_argb = 0xFFCAC4D0;
  uint32_t avatar_bg_argb = 0xFFD3E3FD;
  uint32_t avatar_fg_argb = 0xFF041E49;
  uint32_t accept_bg_argb = 0xFF146C2E;
  uint32_t accept_fg_argb = 0xFFFFFFFF;
  uint32_t decline_bg_argb = 0xFFF9DEDC;
  uint32_t decline_fg_argb = 0xFF410E0B;
};

// Standalone always-on-top compact Material You popup window for incoming SIP calls.
class IncomingCallPopup {
 public:
  using ActionCallback =
      std::function<void(const std::string& call_id, const std::string& action)>;

  explicit IncomingCallPopup(ActionCallback on_action);
  ~IncomingCallPopup();

  void Show(const IncomingCallPopupData& data);
  void Hide();
  bool IsVisible() const { return hwnd_ != nullptr && ::IsWindowVisible(hwnd_) != 0; }

 private:
  static LRESULT CALLBACK StaticWndProc(HWND hwnd, UINT msg, WPARAM wparam,
                                        LPARAM lparam) noexcept;
  LRESULT HandleMessage(HWND hwnd, UINT msg, WPARAM wparam,
                        LPARAM lparam) noexcept;
  void EnsureWindowCreated();
  void PositionBottomRight();
  void Paint(HDC hdc);
  int HitTest(int x, int y) const;

  ActionCallback on_action_;
  IncomingCallPopupData data_;
  HWND hwnd_ = nullptr;
  ULONG_PTR gdiplus_token_ = 0;
  bool gdiplus_ready_ = false;

  RECT answer_rect_{};
  RECT decline_rect_{};
  RECT ignore_rect_{};
  int hovered_zone_ = 0;  // 0=none, 1=answer, 2=decline, 3=ignore
  bool tracking_mouse_ = false;
};

#endif  // RUNNER_INCOMING_CALL_POPUP_H_
