#include "incoming_call_popup.h"

#include <dwmapi.h>
#include <objidl.h>

#include <algorithm>
using std::max;
using std::min;
#include <gdiplus.h>

#ifndef DWMWA_WINDOW_CORNER_PREFERENCE
#define DWMWA_WINDOW_CORNER_PREFERENCE 33
#endif

namespace {

constexpr wchar_t kPopupClassName[] = L"MaterialSipIncomingCallPopup";
constexpr int kLogicalWidth = 372;
constexpr int kLogicalHeight = 166;

Gdiplus::Color ToGdipColor(uint32_t argb) {
  return Gdiplus::Color(static_cast<BYTE>((argb >> 24) & 0xFF),
                        static_cast<BYTE>((argb >> 16) & 0xFF),
                        static_cast<BYTE>((argb >> 8) & 0xFF),
                        static_cast<BYTE>(argb & 0xFF));
}

Gdiplus::Color AdjustBrightness(uint32_t argb, int delta) {
  const auto clamp = [](int v) -> BYTE {
    return static_cast<BYTE>(std::clamp(v, 0, 255));
  };
  return Gdiplus::Color(
      static_cast<BYTE>((argb >> 24) & 0xFF),
      clamp(static_cast<int>((argb >> 16) & 0xFF) + delta),
      clamp(static_cast<int>((argb >> 8) & 0xFF) + delta),
      clamp(static_cast<int>(argb & 0xFF) + delta));
}

void AddRoundedRectPath(Gdiplus::GraphicsPath& path, const Gdiplus::RectF& rect,
                        float radius) {
  const float max_r = std::min(rect.Width, rect.Height) * 0.5f;
  const float r = std::min(radius, max_r);
  const float d = r * 2.0f;
  path.AddArc(rect.X, rect.Y, d, d, 180.0f, 90.0f);
  path.AddArc(rect.GetRight() - d, rect.Y, d, d, 270.0f, 90.0f);
  path.AddArc(rect.GetRight() - d, rect.GetBottom() - d, d, d, 0.0f, 90.0f);
  path.AddArc(rect.X, rect.GetBottom() - d, d, d, 90.0f, 90.0f);
  path.CloseFigure();
}

std::wstring ExtractInitials(const std::wstring& name) {
  if (name.empty()) {
    return L"?";
  }
  std::wstring out;
  out.push_back(static_cast<wchar_t>(::towupper(name[0])));
  const size_t space = name.find(L' ');
  if (space != std::wstring::npos && space + 1 < name.size()) {
    out.push_back(static_cast<wchar_t>(::towupper(name[space + 1])));
  }
  return out;
}

float ScaleForHwnd(HWND hwnd) {
  const UINT dpi = hwnd ? ::GetDpiForWindow(hwnd) : 96;
  return static_cast<float>(dpi) / 96.0f;
}

}  // namespace

IncomingCallPopup::IncomingCallPopup(ActionCallback on_action)
    : on_action_(std::move(on_action)) {
  Gdiplus::GdiplusStartupInput input;
  if (Gdiplus::GdiplusStartup(&gdiplus_token_, &input, nullptr) ==
      Gdiplus::Ok) {
    gdiplus_ready_ = true;
  }
}

IncomingCallPopup::~IncomingCallPopup() {
  if (hwnd_ != nullptr) {
    ::DestroyWindow(hwnd_);
    hwnd_ = nullptr;
  }
  if (gdiplus_ready_) {
    Gdiplus::GdiplusShutdown(gdiplus_token_);
    gdiplus_ready_ = false;
  }
}

void IncomingCallPopup::EnsureWindowCreated() {
  if (hwnd_ != nullptr) {
    return;
  }

  HINSTANCE instance = ::GetModuleHandle(nullptr);
  WNDCLASSEXW wc{};
  wc.cbSize = sizeof(WNDCLASSEXW);
  wc.style = CS_HREDRAW | CS_VREDRAW | CS_DROPSHADOW;
  wc.lpfnWndProc = IncomingCallPopup::StaticWndProc;
  wc.hInstance = instance;
  wc.hCursor = ::LoadCursor(nullptr, IDC_ARROW);
  wc.lpszClassName = kPopupClassName;
  ::RegisterClassExW(&wc);

  hwnd_ = ::CreateWindowExW(
      WS_EX_TOPMOST | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE,
      kPopupClassName,
      L"MaterialSIP Incoming Call",
      WS_POPUP,
      0, 0, kLogicalWidth, kLogicalHeight,
      nullptr, nullptr, instance, this);

  if (hwnd_ != nullptr) {
    // Enable native Windows 11 rounded corners when supported.
    const DWORD corner_pref = 2;  // DWMWCP_ROUND
    ::DwmSetWindowAttribute(hwnd_, DWMWA_WINDOW_CORNER_PREFERENCE,
                            &corner_pref, sizeof(corner_pref));
  }
}

void IncomingCallPopup::PositionBottomRight() {
  if (hwnd_ == nullptr) {
    return;
  }
  const float scale = ScaleForHwnd(hwnd_);
  const int width = static_cast<int>(kLogicalWidth * scale);
  const int height = static_cast<int>(kLogicalHeight * scale);
  const int margin = static_cast<int>(18 * scale);

  RECT work_area{};
  ::SystemParametersInfoW(SPI_GETWORKAREA, 0, &work_area, 0);
  const int x = work_area.right - width - margin;
  const int y = work_area.bottom - height - margin;

  ::SetWindowPos(hwnd_, HWND_TOPMOST, x, y, width, height,
                 SWP_NOACTIVATE | SWP_SHOWWINDOW);
}

void IncomingCallPopup::Show(const IncomingCallPopupData& data) {
  data_ = data;
  hovered_zone_ = 0;
  EnsureWindowCreated();
  if (hwnd_ == nullptr) {
    return;
  }
  PositionBottomRight();
  ::InvalidateRect(hwnd_, nullptr, FALSE);
  ::UpdateWindow(hwnd_);
}

void IncomingCallPopup::Hide() {
  if (hwnd_ != nullptr) {
    ::ShowWindow(hwnd_, SW_HIDE);
  }
  hovered_zone_ = 0;
}

int IncomingCallPopup::HitTest(int x, int y) const {
  const POINT pt{x, y};
  if (::PtInRect(&answer_rect_, pt)) return 1;
  if (::PtInRect(&decline_rect_, pt)) return 2;
  if (::PtInRect(&ignore_rect_, pt)) return 3;
  return 0;
}

void IncomingCallPopup::Paint(HDC hdc) {
  RECT client{};
  ::GetClientRect(hwnd_, &client);
  const int w = client.right - client.left;
  const int h = client.bottom - client.top;
  if (w <= 0 || h <= 0 || !gdiplus_ready_) {
    return;
  }

  HDC mem_dc = ::CreateCompatibleDC(hdc);
  HBITMAP mem_bmp = ::CreateCompatibleBitmap(hdc, w, h);
  HGDIOBJ old_bmp = ::SelectObject(mem_dc, mem_bmp);

  {
    Gdiplus::Graphics g(mem_dc);
    g.SetSmoothingMode(Gdiplus::SmoothingModeAntiAlias);
    g.SetTextRenderingHint(Gdiplus::TextRenderingHintClearTypeGridFit);

    const float s = ScaleForHwnd(hwnd_);

    // Surface background + subtle M3 accent border
    Gdiplus::SolidBrush bg_brush(ToGdipColor(data_.surface_argb));
    g.FillRectangle(&bg_brush, 0, 0, w, h);

    Gdiplus::Pen border_pen(ToGdipColor(data_.border_argb), 1.5f * s);
    Gdiplus::GraphicsPath frame_path;
    AddRoundedRectPath(
        frame_path,
        Gdiplus::RectF(1.0f * s, 1.0f * s, static_cast<float>(w) - 2.0f * s,
                       static_cast<float>(h) - 2.0f * s),
        12.0f * s);
    g.DrawPath(&border_pen, &frame_path);

    const float pad = 16.0f * s;

    // Squircle monogram avatar
    const float avatar_size = 48.0f * s;
    const Gdiplus::RectF avatar_rect(pad, pad, avatar_size, avatar_size);
    Gdiplus::GraphicsPath avatar_path;
    AddRoundedRectPath(avatar_path, avatar_rect, 14.0f * s);
    Gdiplus::SolidBrush avatar_brush(ToGdipColor(data_.avatar_bg_argb));
    g.FillPath(&avatar_brush, &avatar_path);

    Gdiplus::FontFamily font_family(L"Segoe UI");
    Gdiplus::Font avatar_font(&font_family, 15.0f * s, Gdiplus::FontStyleBold,
                              Gdiplus::UnitPixel);
    Gdiplus::SolidBrush avatar_fg(ToGdipColor(data_.avatar_fg_argb));
    Gdiplus::StringFormat center_fmt;
    center_fmt.SetAlignment(Gdiplus::StringAlignmentCenter);
    center_fmt.SetLineAlignment(Gdiplus::StringAlignmentCenter);
    const std::wstring initials = ExtractInitials(data_.caller_name);
    g.DrawString(initials.c_str(), -1, &avatar_font, avatar_rect, &center_fmt,
                 &avatar_fg);

    // Ignore (close/silence) button in top-right
    const float ignore_size = 32.0f * s;
    const Gdiplus::RectF ignore_rf(static_cast<float>(w) - pad - ignore_size,
                                   pad, ignore_size, ignore_size);
    ignore_rect_ = RECT{static_cast<LONG>(ignore_rf.X),
                        static_cast<LONG>(ignore_rf.Y),
                        static_cast<LONG>(ignore_rf.GetRight()),
                        static_cast<LONG>(ignore_rf.GetBottom())};
    if (hovered_zone_ == 3) {
      Gdiplus::SolidBrush hover_bg(AdjustBrightness(data_.surface_argb, 18));
      g.FillEllipse(&hover_bg, ignore_rf);
    }
    Gdiplus::Pen x_pen(ToGdipColor(data_.on_surface_variant_argb), 1.8f * s);
    const float cx = ignore_rf.X + ignore_size * 0.5f;
    const float cy = ignore_rf.Y + ignore_size * 0.5f;
    const float arm = 5.0f * s;
    g.DrawLine(&x_pen, cx - arm, cy - arm, cx + arm, cy + arm);
    g.DrawLine(&x_pen, cx + arm, cy - arm, cx - arm, cy + arm);

    // Caller metadata text
    const float text_x = pad + avatar_size + 12.0f * s;
    const float text_w = ignore_rf.X - text_x - 8.0f * s;

    Gdiplus::StringFormat left_fmt;
    left_fmt.SetTrimming(Gdiplus::StringTrimmingEllipsisCharacter);
    left_fmt.SetFormatFlags(Gdiplus::StringFormatFlagsNoWrap);

    Gdiplus::Font sub_font(&font_family, 12.0f * s, Gdiplus::FontStyleRegular,
                           Gdiplus::UnitPixel);
    Gdiplus::SolidBrush sub_brush(ToGdipColor(data_.on_surface_variant_argb));
    g.DrawString(data_.subtitle.c_str(), -1, &sub_font,
                 Gdiplus::RectF(text_x, pad - 1.0f * s, text_w, 18.0f * s),
                 &left_fmt, &sub_brush);

    Gdiplus::Font name_font(&font_family, 18.0f * s, Gdiplus::FontStyleBold,
                            Gdiplus::UnitPixel);
    Gdiplus::SolidBrush name_brush(ToGdipColor(data_.on_surface_argb));
    g.DrawString(data_.caller_name.c_str(), -1, &name_font,
                 Gdiplus::RectF(text_x, pad + 18.0f * s, text_w, 26.0f * s),
                 &left_fmt, &name_brush);

    if (!data_.caller_number.empty()) {
      Gdiplus::Font num_font(&font_family, 13.0f * s, Gdiplus::FontStyleRegular,
                             Gdiplus::UnitPixel);
      g.DrawString(data_.caller_number.c_str(), -1, &num_font,
                   Gdiplus::RectF(text_x, pad + 44.0f * s, text_w, 20.0f * s),
                   &left_fmt, &sub_brush);
    }

    // Bottom expressive action buttons: Decline (rounded-rect) + Answer (wide stadium pill)
    const float btn_h = 46.0f * s;
    const float btn_y = static_cast<float>(h) - pad - btn_h;
    const float gap = 10.0f * s;
    const float avail_w = static_cast<float>(w) - 2.0f * pad - gap;
    const float decline_w = avail_w * 0.44f;
    const float answer_w = avail_w - decline_w;

    const Gdiplus::RectF decline_rf(pad, btn_y, decline_w, btn_h);
    const Gdiplus::RectF answer_rf(pad + decline_w + gap, btn_y, answer_w,
                                   btn_h);
    decline_rect_ = RECT{static_cast<LONG>(decline_rf.X),
                         static_cast<LONG>(decline_rf.Y),
                         static_cast<LONG>(decline_rf.GetRight()),
                         static_cast<LONG>(decline_rf.GetBottom())};
    answer_rect_ = RECT{static_cast<LONG>(answer_rf.X),
                        static_cast<LONG>(answer_rf.Y),
                        static_cast<LONG>(answer_rf.GetRight()),
                        static_cast<LONG>(answer_rf.GetBottom())};

    Gdiplus::Font btn_font(&font_family, 14.0f * s, Gdiplus::FontStyleBold,
                           Gdiplus::UnitPixel);

    // Decline button
    Gdiplus::GraphicsPath decline_path;
    AddRoundedRectPath(decline_path, decline_rf, 14.0f * s);
    Gdiplus::SolidBrush decline_bg(
        hovered_zone_ == 2 ? AdjustBrightness(data_.decline_bg_argb, 14)
                           : ToGdipColor(data_.decline_bg_argb));
    g.FillPath(&decline_bg, &decline_path);
    Gdiplus::SolidBrush decline_fg(ToGdipColor(data_.decline_fg_argb));
    g.DrawString(data_.decline_label.c_str(), -1, &btn_font, decline_rf,
                 &center_fmt, &decline_fg);

    // Answer pill
    Gdiplus::GraphicsPath answer_path;
    AddRoundedRectPath(answer_path, answer_rf, btn_h * 0.5f);
    Gdiplus::SolidBrush answer_bg(
        hovered_zone_ == 1 ? AdjustBrightness(data_.accept_bg_argb, 16)
                           : ToGdipColor(data_.accept_bg_argb));
    g.FillPath(&answer_bg, &answer_path);
    Gdiplus::SolidBrush answer_fg(ToGdipColor(data_.accept_fg_argb));
    g.DrawString(data_.answer_label.c_str(), -1, &btn_font, answer_rf,
                 &center_fmt, &answer_fg);
  }

  ::BitBlt(hdc, 0, 0, w, h, mem_dc, 0, 0, SRCCOPY);
  ::SelectObject(mem_dc, old_bmp);
  ::DeleteObject(mem_bmp);
  ::DeleteDC(mem_dc);
}

LRESULT CALLBACK IncomingCallPopup::StaticWndProc(HWND hwnd, UINT msg,
                                                  WPARAM wparam,
                                                  LPARAM lparam) noexcept {
  IncomingCallPopup* self = nullptr;
  if (msg == WM_NCCREATE) {
    auto* cs = reinterpret_cast<CREATESTRUCTW*>(lparam);
    self = reinterpret_cast<IncomingCallPopup*>(cs->lpCreateParams);
    ::SetWindowLongPtrW(hwnd, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(self));
  } else {
    self = reinterpret_cast<IncomingCallPopup*>(
        ::GetWindowLongPtrW(hwnd, GWLP_USERDATA));
  }
  if (self != nullptr) {
    return self->HandleMessage(hwnd, msg, wparam, lparam);
  }
  return ::DefWindowProcW(hwnd, msg, wparam, lparam);
}

LRESULT IncomingCallPopup::HandleMessage(HWND hwnd, UINT msg, WPARAM wparam,
                                         LPARAM lparam) noexcept {
  switch (msg) {
    case WM_PAINT: {
      PAINTSTRUCT ps{};
      HDC hdc = ::BeginPaint(hwnd, &ps);
      Paint(hdc);
      ::EndPaint(hwnd, &ps);
      return 0;
    }
    case WM_MOUSEMOVE: {
      if (!tracking_mouse_) {
        TRACKMOUSEEVENT tme{};
        tme.cbSize = sizeof(TRACKMOUSEEVENT);
        tme.dwFlags = TME_LEAVE;
        tme.hwndTrack = hwnd;
        ::TrackMouseEvent(&tme);
        tracking_mouse_ = true;
      }
      const int x = static_cast<short>(LOWORD(lparam));
      const int y = static_cast<short>(HIWORD(lparam));
      const int zone = HitTest(x, y);
      if (zone != hovered_zone_) {
        hovered_zone_ = zone;
        ::InvalidateRect(hwnd, nullptr, FALSE);
      }
      ::SetCursor(::LoadCursor(nullptr, zone != 0 ? IDC_HAND : IDC_ARROW));
      return 0;
    }
    case WM_MOUSELEAVE:
      tracking_mouse_ = false;
      if (hovered_zone_ != 0) {
        hovered_zone_ = 0;
        ::InvalidateRect(hwnd, nullptr, FALSE);
      }
      return 0;
    case WM_LBUTTONUP: {
      const int x = static_cast<short>(LOWORD(lparam));
      const int y = static_cast<short>(HIWORD(lparam));
      const int zone = HitTest(x, y);
      if (zone != 0) {
        const std::string call_id = data_.call_id;
        const std::string action =
            zone == 1 ? "answer" : (zone == 2 ? "decline" : "ignore");
        Hide();
        if (on_action_) {
          on_action_(call_id, action);
        }
      }
      return 0;
    }
    default:
      break;
  }
  return ::DefWindowProcW(hwnd, msg, wparam, lparam);
}
