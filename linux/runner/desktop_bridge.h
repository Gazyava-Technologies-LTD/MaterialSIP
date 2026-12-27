#ifndef RUNNER_DESKTOP_BRIDGE_H_
#define RUNNER_DESKTOP_BRIDGE_H_

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

// Lightweight Linux desktop bridge supporting:
// - KDE Plasma 5/6, GNOME (AppIndicator), Waybar, Hyprland, XFCE system tray
//   via org.kde.StatusNotifierItem + com.canonical.dbusmenu over GDBus
//   (native system theme for right-click context menu automatically!).
// - Keep running in tray on window close (delete-event -> gtk_widget_hide).
// - Always-on-top, minimum window bounds, show/quit actions.
typedef struct _LinuxDesktopBridge LinuxDesktopBridge;

LinuxDesktopBridge* linux_desktop_bridge_new(GtkApplication* app,
                                             GtkWindow* window,
                                             FlView* view);
void linux_desktop_bridge_free(LinuxDesktopBridge* bridge);

#endif  // RUNNER_DESKTOP_BRIDGE_H_
