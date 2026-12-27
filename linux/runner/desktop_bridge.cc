#include "desktop_bridge.h"

#include <gio/gio.h>

#include <cmath>
#include <cstdint>
#include <cstring>
#include <string>

namespace {

constexpr const char* kChannelName = "com.materialsip/desktop";
constexpr const char* kSniObjectPath = "/StatusNotifierItem";
constexpr const char* kMenuObjectPath = "/MenuBar";
constexpr const char* kWatcherBusName = "org.kde.StatusNotifierWatcher";
constexpr const char* kWatcherObjectPath = "/StatusNotifierWatcher";
constexpr const char* kWatcherInterface = "org.kde.StatusNotifierWatcher";

constexpr gint32 kMenuIdRoot = 0;
constexpr gint32 kMenuIdShow = 1;
constexpr gint32 kMenuIdSimulate = 2;
constexpr gint32 kMenuIdSep = 3;
constexpr gint32 kMenuIdExit = 4;

const gchar kSniIntrospectionXml[] =
    "<node>"
    "  <interface name='org.kde.StatusNotifierItem'>"
    "    <property name='Category' type='s' access='read'/>"
    "    <property name='Id' type='s' access='read'/>"
    "    <property name='Title' type='s' access='read'/>"
    "    <property name='Status' type='s' access='read'/>"
    "    <property name='WindowId' type='u' access='read'/>"
    "    <property name='IconName' type='s' access='read'/>"
    "    <property name='IconPixmap' type='a(iiay)' access='read'/>"
    "    <property name='ToolTip' type='(sa(iiay)ss)' access='read'/>"
    "    <property name='ItemIsMenu' type='b' access='read'/>"
    "    <property name='Menu' type='o' access='read'/>"
    "    <method name='Activate'>"
    "      <arg name='x' type='i' direction='in'/>"
    "      <arg name='y' type='i' direction='in'/>"
    "    </method>"
    "    <method name='SecondaryActivate'>"
    "      <arg name='x' type='i' direction='in'/>"
    "      <arg name='y' type='i' direction='in'/>"
    "    </method>"
    "    <method name='ContextMenu'>"
    "      <arg name='x' type='i' direction='in'/>"
    "      <arg name='y' type='i' direction='in'/>"
    "    </method>"
    "    <signal name='NewIcon'/>"
    "    <signal name='NewToolTip'/>"
    "    <signal name='NewStatus'>"
    "      <arg name='status' type='s'/>"
    "    </signal>"
    "  </interface>"
    "</node>";

const gchar kDbusMenuIntrospectionXml[] =
    "<node>"
    "  <interface name='com.canonical.dbusmenu'>"
    "    <property name='Version' type='u' access='read'/>"
    "    <property name='TextDirection' type='s' access='read'/>"
    "    <property name='Status' type='s' access='read'/>"
    "    <method name='GetLayout'>"
    "      <arg name='parentId' type='i' direction='in'/>"
    "      <arg name='recursionDepth' type='i' direction='in'/>"
    "      <arg name='propertyNames' type='as' direction='in'/>"
    "      <arg name='revision' type='u' direction='out'/>"
    "      <arg name='layout' type='(ia{sv}av)' direction='out'/>"
    "    </method>"
    "    <method name='GetGroupProperties'>"
    "      <arg name='ids' type='ai' direction='in'/>"
    "      <arg name='propertyNames' type='as' direction='in'/>"
    "      <arg name='properties' type='a(ia{sv})' direction='out'/>"
    "    </method>"
    "    <method name='GetProperty'>"
    "      <arg name='id' type='i' direction='in'/>"
    "      <arg name='name' type='s' direction='in'/>"
    "      <arg name='value' type='v' direction='out'/>"
    "    </method>"
    "    <method name='Event'>"
    "      <arg name='id' type='i' direction='in'/>"
    "      <arg name='eventId' type='s' direction='in'/>"
    "      <arg name='data' type='v' direction='in'/>"
    "      <arg name='timestamp' type='u' direction='in'/>"
    "    </method>"
    "    <method name='AboutToShow'>"
    "      <arg name='id' type='i' direction='in'/>"
    "      <arg name='needUpdate' type='b' direction='out'/>"
    "    </method>"
    "    <signal name='LayoutUpdated'>"
    "      <arg name='revision' type='u'/>"
    "      <arg name='parent' type='i'/>"
    "    </signal>"
    "  </interface>"
    "</node>";

}  // namespace

struct _LinuxDesktopBridge {
  GtkApplication* app = nullptr;
  GtkWindow* window = nullptr;
  FlMethodChannel* channel = nullptr;

  GDBusConnection* bus = nullptr;
  GDBusNodeInfo* sni_node_info = nullptr;
  GDBusNodeInfo* menu_node_info = nullptr;
  guint sni_reg_id = 0;
  guint menu_reg_id = 0;
  guint watcher_watch_id = 0;
  gulong delete_handler_id = 0;

  bool app_held = false;
  bool minimize_to_tray = true;
  bool always_on_top = false;
  bool quitting = false;
  gint min_width = 340;
  gint min_height = 560;

  std::string status = "offline";
  std::string tooltip = "MaterialSIP";
  std::string show_label = "Open MaterialSIP";
  std::string simulate_label = "Simulate incoming call";
  std::string exit_label = "Quit";
  bool show_simulate = false;
  guint32 menu_revision = 1;
};

static std::string GetMapString(FlValue* map, const char* key,
                                const std::string& fallback) {
  if (map == nullptr || fl_value_get_type(map) != FL_VALUE_TYPE_MAP) {
    return fallback;
  }
  FlValue* v = fl_value_lookup_string(map, key);
  if (v != nullptr && fl_value_get_type(v) == FL_VALUE_TYPE_STRING) {
    return fl_value_get_string(v);
  }
  return fallback;
}

static bool GetMapBool(FlValue* map, const char* key, bool fallback) {
  if (map == nullptr || fl_value_get_type(map) != FL_VALUE_TYPE_MAP) {
    return fallback;
  }
  FlValue* v = fl_value_lookup_string(map, key);
  if (v != nullptr && fl_value_get_type(v) == FL_VALUE_TYPE_BOOL) {
    return fl_value_get_bool(v);
  }
  return fallback;
}

static gint GetMapInt(FlValue* map, const char* key, gint fallback) {
  if (map == nullptr || fl_value_get_type(map) != FL_VALUE_TYPE_MAP) {
    return fallback;
  }
  FlValue* v = fl_value_lookup_string(map, key);
  if (v != nullptr && fl_value_get_type(v) == FL_VALUE_TYPE_INT) {
    return static_cast<gint>(fl_value_get_int(v));
  }
  return fallback;
}

static void ShowMainWindow(LinuxDesktopBridge* self) {
  if (self->window == nullptr) {
    return;
  }
  gtk_widget_show(GTK_WIDGET(self->window));
  gtk_window_deiconify(self->window);
  gtk_window_present(self->window);
}

static void ToggleMainWindow(LinuxDesktopBridge* self) {
  if (self->window == nullptr) {
    return;
  }
  if (gtk_widget_get_visible(GTK_WIDGET(self->window)) &&
      gtk_window_is_active(self->window)) {
    if (self->minimize_to_tray) {
      gtk_widget_hide(GTK_WIDGET(self->window));
    } else {
      gtk_window_iconify(self->window);
    }
  } else {
    ShowMainWindow(self);
  }
}

static void QuitApp(LinuxDesktopBridge* self) {
  self->quitting = true;
  if (self->app_held && self->app != nullptr) {
    g_application_release(G_APPLICATION(self->app));
    self->app_held = false;
  }
  if (self->window != nullptr) {
    gtk_widget_destroy(GTK_WIDGET(self->window));
    self->window = nullptr;
  }
}

// Builds a crisp 32x32 ARGB32 icon matching the 1C Dark disc with a small
// status indicator dot in the bottom-right corner for KDE/Linux panels.
static GVariant* BuildStatusPixmap(const std::string& status) {
  constexpr gint kSize = 32;
  guchar pixels[kSize * kSize * 4];
  std::memset(pixels, 0, sizeof(pixels));

  uint8_t dot_r = 0x8E, dot_g = 0x8E, dot_b = 0x93;  // offline grey
  if (status == "online") {
    dot_r = 0x34;
    dot_g = 0xC7;
    dot_b = 0x59;
  } else if (status == "calling") {
    dot_r = 0xFF;
    dot_g = 0xCC;
    dot_b = 0x00;
  } else if (status == "error") {
    dot_r = 0xFF;
    dot_g = 0x3B;
    dot_b = 0x30;
  }

  for (gint y = 0; y < kSize; ++y) {
    for (gint x = 0; x < kSize; ++x) {
      const float dx = (static_cast<float>(x) + 0.5f) - 16.0f;
      const float dy = (static_cast<float>(y) + 0.5f) - 16.0f;
      const float dist = std::sqrt(dx * dx + dy * dy);
      uint8_t a = 0, r = 0, g = 0, b = 0;

      // Dark circular base disc (1C Dark)
      if (dist <= 14.5f) {
        a = 255;
        r = 0x10;
        g = 0x10;
        b = 0x10;
        // Latvian 2:1:2 carmine/white/carmine inner accent ring
        if (dist <= 9.5f && dist >= 5.2f) {
          if (y >= 14 && y <= 17) {
            r = 0xFF;
            g = 0xFF;
            b = 0xFF;
          } else {
            r = 0x9E;
            g = 0x30;
            b = 0x39;
          }
        }
      }

      // Status dot in bottom-right corner
      const float sdx = (static_cast<float>(x) + 0.5f) - 24.5f;
      const float sdy = (static_cast<float>(y) + 0.5f) - 24.5f;
      const float sdist = std::sqrt(sdx * sdx + sdy * sdy);
      if (sdist <= 6.2f) {
        a = 255;
        if (sdist <= 4.7f) {
          r = dot_r;
          g = dot_g;
          b = dot_b;
        } else {
          r = 0x10;
          g = 0x10;
          b = 0x10;
        }
      }

      const size_t idx = static_cast<size_t>((y * kSize + x) * 4);
      pixels[idx + 0] = a;
      pixels[idx + 1] = r;
      pixels[idx + 2] = g;
      pixels[idx + 3] = b;
    }
  }

  GVariantBuilder outer;
  g_variant_builder_init(&outer, G_VARIANT_TYPE("a(iiay)"));
  GVariant* bytes = g_variant_new_fixed_array(
      G_VARIANT_TYPE_BYTE, pixels, sizeof(pixels), sizeof(guchar));
  g_variant_builder_add(&outer, "(ii@ay)", kSize, kSize, bytes);
  return g_variant_builder_end(&outer);
}

static GVariant* BuildMenuItemProps(LinuxDesktopBridge* self, gint32 id) {
  GVariantBuilder props;
  g_variant_builder_init(&props, G_VARIANT_TYPE("a{sv}"));
  if (id == kMenuIdRoot) {
    g_variant_builder_add(&props, "{sv}", "children-display",
                          g_variant_new_string("submenu"));
  } else if (id == kMenuIdShow) {
    g_variant_builder_add(&props, "{sv}", "label",
                          g_variant_new_string(self->show_label.c_str()));
    g_variant_builder_add(&props, "{sv}", "enabled",
                          g_variant_new_boolean(TRUE));
  } else if (id == kMenuIdSimulate) {
    g_variant_builder_add(&props, "{sv}", "label",
                          g_variant_new_string(self->simulate_label.c_str()));
    g_variant_builder_add(&props, "{sv}", "enabled",
                          g_variant_new_boolean(TRUE));
    g_variant_builder_add(
        &props, "{sv}", "visible",
        g_variant_new_boolean(self->show_simulate ? TRUE : FALSE));
  } else if (id == kMenuIdSep) {
    g_variant_builder_add(&props, "{sv}", "type",
                          g_variant_new_string("separator"));
  } else if (id == kMenuIdExit) {
    g_variant_builder_add(&props, "{sv}", "label",
                          g_variant_new_string(self->exit_label.c_str()));
    g_variant_builder_add(&props, "{sv}", "enabled",
                          g_variant_new_boolean(TRUE));
  }
  return g_variant_builder_end(&props);
}

static GVariant* BuildMenuItemNode(LinuxDesktopBridge* self, gint32 id) {
  GVariantBuilder children;
  g_variant_builder_init(&children, G_VARIANT_TYPE("av"));
  if (id == kMenuIdRoot) {
    g_variant_builder_add(&children, "v",
                          BuildMenuItemNode(self, kMenuIdShow));
    if (self->show_simulate) {
      g_variant_builder_add(&children, "v",
                            BuildMenuItemNode(self, kMenuIdSimulate));
    }
    g_variant_builder_add(&children, "v", BuildMenuItemNode(self, kMenuIdSep));
    g_variant_builder_add(&children, "v",
                          BuildMenuItemNode(self, kMenuIdExit));
  }
  return g_variant_new("(i@a{sv}@av)", id, BuildMenuItemProps(self, id),
                       g_variant_builder_end(&children));
}

static void RegisterWithWatcher(LinuxDesktopBridge* self) {
  if (self->bus == nullptr) {
    return;
  }
  g_dbus_connection_call(
      self->bus, kWatcherBusName, kWatcherObjectPath, kWatcherInterface,
      "RegisterStatusNotifierItem", g_variant_new("(s)", kSniObjectPath),
      nullptr, G_DBUS_CALL_FLAGS_NONE, -1, nullptr, nullptr, nullptr);
}

static void EmitTrayUpdates(LinuxDesktopBridge* self, bool layout_changed) {
  if (self->bus == nullptr) {
    return;
  }
  g_dbus_connection_emit_signal(self->bus, nullptr, kSniObjectPath,
                                "org.kde.StatusNotifierItem", "NewIcon",
                                nullptr, nullptr);
  g_dbus_connection_emit_signal(self->bus, nullptr, kSniObjectPath,
                                "org.kde.StatusNotifierItem", "NewToolTip",
                                nullptr, nullptr);
  if (layout_changed) {
    self->menu_revision++;
    g_dbus_connection_emit_signal(
        self->bus, nullptr, kMenuObjectPath, "com.canonical.dbusmenu",
        "LayoutUpdated", g_variant_new("(ui)", self->menu_revision, 0),
        nullptr);
  }
}

static void HandleSniMethodCall(GDBusConnection*, const gchar*, const gchar*,
                                const gchar*, const gchar* method_name,
                                GVariant*, GDBusMethodInvocation* invocation,
                                gpointer user_data) {
  auto* self = static_cast<LinuxDesktopBridge*>(user_data);
  if (g_strcmp0(method_name, "Activate") == 0) {
    ToggleMainWindow(self);
    g_dbus_method_invocation_return_value(invocation, nullptr);
  } else if (g_strcmp0(method_name, "SecondaryActivate") == 0) {
    ShowMainWindow(self);
    g_dbus_method_invocation_return_value(invocation, nullptr);
  } else if (g_strcmp0(method_name, "ContextMenu") == 0) {
    // KDE Plasma uses Menu property (com.canonical.dbusmenu) for native themed menus.
    g_dbus_method_invocation_return_value(invocation, nullptr);
  } else {
    g_dbus_method_invocation_return_error(invocation, G_DBUS_ERROR,
                                          G_DBUS_ERROR_UNKNOWN_METHOD,
                                          "Unknown SNI method");
  }
}

static GVariant* HandleSniGetProperty(GDBusConnection*, const gchar*,
                                      const gchar*, const gchar*,
                                      const gchar* property_name, GError**,
                                      gpointer user_data) {
  auto* self = static_cast<LinuxDesktopBridge*>(user_data);
  if (g_strcmp0(property_name, "Category") == 0) {
    return g_variant_new_string("Communications");
  }
  if (g_strcmp0(property_name, "Id") == 0) {
    return g_variant_new_string(APPLICATION_ID);
  }
  if (g_strcmp0(property_name, "Title") == 0) {
    return g_variant_new_string("MaterialSIP");
  }
  if (g_strcmp0(property_name, "Status") == 0) {
    return g_variant_new_string(self->status == "calling" ? "NeedsAttention"
                                                          : "Active");
  }
  if (g_strcmp0(property_name, "WindowId") == 0) {
    return g_variant_new_uint32(0);
  }
  if (g_strcmp0(property_name, "IconName") == 0) {
    return g_variant_new_string(APPLICATION_ID);
  }
  if (g_strcmp0(property_name, "IconPixmap") == 0) {
    return BuildStatusPixmap(self->status);
  }
  if (g_strcmp0(property_name, "ToolTip") == 0) {
    GVariantBuilder empty_pix;
    g_variant_builder_init(&empty_pix, G_VARIANT_TYPE("a(iiay)"));
    return g_variant_new("(sa(iiay)ss)", APPLICATION_ID, &empty_pix,
                         "MaterialSIP", self->tooltip.c_str());
  }
  if (g_strcmp0(property_name, "ItemIsMenu") == 0) {
    return g_variant_new_boolean(FALSE);
  }
  if (g_strcmp0(property_name, "Menu") == 0) {
    return g_variant_new_object_path(kMenuObjectPath);
  }
  return nullptr;
}

static void HandleMenuMethodCall(GDBusConnection*, const gchar*, const gchar*,
                                 const gchar*, const gchar* method_name,
                                 GVariant* parameters,
                                 GDBusMethodInvocation* invocation,
                                 gpointer user_data) {
  auto* self = static_cast<LinuxDesktopBridge*>(user_data);
  if (g_strcmp0(method_name, "GetLayout") == 0) {
    gint32 parent_id = 0;
    g_variant_get(parameters, "(iias)", &parent_id, nullptr, nullptr);
    GVariant* layout = BuildMenuItemNode(self, parent_id);
    g_dbus_method_invocation_return_value(
        invocation, g_variant_new("(u@*)", self->menu_revision, layout));
  } else if (g_strcmp0(method_name, "GetGroupProperties") == 0) {
    GVariantIter* iter = nullptr;
    g_variant_get(parameters, "(aias)", &iter, nullptr);
    GVariantBuilder arr;
    g_variant_builder_init(&arr, G_VARIANT_TYPE("a(ia{sv})"));
    gint32 id = 0;
    while (g_variant_iter_next(iter, "i", &id)) {
      g_variant_builder_add(&arr, "(i@a{sv})", id,
                            BuildMenuItemProps(self, id));
    }
    g_variant_iter_free(iter);
    g_dbus_method_invocation_return_value(
        invocation, g_variant_new("(@a(ia{sv}))", g_variant_builder_end(&arr)));
  } else if (g_strcmp0(method_name, "GetProperty") == 0) {
    gint32 id = 0;
    const gchar* name = nullptr;
    g_variant_get(parameters, "(is)", &id, &name);
    GVariant* props = BuildMenuItemProps(self, id);
    GVariant* val = g_variant_lookup_value(props, name, nullptr);
    g_variant_unref(props);
    if (val != nullptr) {
      g_dbus_method_invocation_return_value(invocation,
                                            g_variant_new("(v)", val));
      g_variant_unref(val);
    } else {
      g_dbus_method_invocation_return_value(
          invocation, g_variant_new("(v)", g_variant_new_string("")));
    }
  } else if (g_strcmp0(method_name, "Event") == 0) {
    gint32 id = 0;
    const gchar* event_id = nullptr;
    g_variant_get(parameters, "(isvu)", &id, &event_id, nullptr, nullptr);
    if (g_strcmp0(event_id, "clicked") == 0) {
      if (id == kMenuIdShow) {
        ShowMainWindow(self);
      } else if (id == kMenuIdSimulate && self->channel != nullptr) {
        fl_method_channel_invoke_method(self->channel, "traySimulateIncoming",
                                        nullptr, nullptr, nullptr, nullptr);
      } else if (id == kMenuIdExit) {
        QuitApp(self);
      }
    }
    g_dbus_method_invocation_return_value(invocation, nullptr);
  } else if (g_strcmp0(method_name, "AboutToShow") == 0) {
    g_dbus_method_invocation_return_value(invocation,
                                          g_variant_new("(b)", TRUE));
  } else {
    g_dbus_method_invocation_return_error(invocation, G_DBUS_ERROR,
                                          G_DBUS_ERROR_UNKNOWN_METHOD,
                                          "Unknown dbusmenu method");
  }
}

static GVariant* HandleMenuGetProperty(GDBusConnection*, const gchar*,
                                       const gchar*, const gchar*,
                                       const gchar* property_name, GError**,
                                       gpointer) {
  if (g_strcmp0(property_name, "Version") == 0) {
    return g_variant_new_uint32(3);
  }
  if (g_strcmp0(property_name, "TextDirection") == 0) {
    return g_variant_new_string("ltr");
  }
  if (g_strcmp0(property_name, "Status") == 0) {
    return g_variant_new_string("normal");
  }
  return nullptr;
}

static void OnWatcherAppeared(GDBusConnection*, const gchar*, const gchar*,
                              gpointer user_data) {
  RegisterWithWatcher(static_cast<LinuxDesktopBridge*>(user_data));
}

static gboolean OnWindowDeleteEvent(GtkWidget* widget, GdkEvent*,
                                    gpointer user_data) {
  auto* self = static_cast<LinuxDesktopBridge*>(user_data);
  if (self->minimize_to_tray && !self->quitting && self->sni_reg_id != 0) {
    gtk_widget_hide(widget);
    return TRUE;
  }
  if (self->app_held && self->app != nullptr) {
    g_application_release(G_APPLICATION(self->app));
    self->app_held = false;
  }
  return FALSE;
}

static void HandleFlutterMethodCall(FlMethodChannel*,
                                    FlMethodCall* method_call,
                                    gpointer user_data) {
  auto* self = static_cast<LinuxDesktopBridge*>(user_data);
  const gchar* method = fl_method_call_get_name(method_call);
  FlValue* args = fl_method_call_get_args(method_call);

  if (g_strcmp0(method, "configureWindow") == 0) {
    self->minimize_to_tray =
        GetMapBool(args, "minimizeToTray", self->minimize_to_tray);
    self->always_on_top = GetMapBool(args, "alwaysOnTop", self->always_on_top);
    self->min_width = GetMapInt(args, "minWidth", self->min_width);
    self->min_height = GetMapInt(args, "minHeight", self->min_height);
    if (self->window != nullptr) {
      gtk_window_set_keep_above(self->window,
                                self->always_on_top ? TRUE : FALSE);
      GdkGeometry hints = {};
      hints.min_width = self->min_width;
      hints.min_height = self->min_height;
      gtk_window_set_geometry_hints(self->window, nullptr, &hints,
                                    GDK_HINT_MIN_SIZE);
    }
    fl_method_call_respond_success(method_call, nullptr, nullptr);
  } else if (g_strcmp0(method, "updateTray") == 0) {
    const std::string next_status = GetMapString(args, "status", self->status);
    const std::string next_tooltip =
        GetMapString(args, "tooltip", self->tooltip);
    const std::string next_show =
        GetMapString(args, "showLabel", self->show_label);
    const std::string next_sim =
        GetMapString(args, "simulateLabel", self->simulate_label);
    const std::string next_exit =
        GetMapString(args, "exitLabel", self->exit_label);
    const bool next_show_sim =
        GetMapBool(args, "showSimulate", self->show_simulate);

    const bool layout_changed = (next_show != self->show_label) ||
                                (next_sim != self->simulate_label) ||
                                (next_exit != self->exit_label) ||
                                (next_show_sim != self->show_simulate);
    self->status = next_status;
    self->tooltip = next_tooltip;
    self->show_label = next_show;
    self->simulate_label = next_sim;
    self->exit_label = next_exit;
    self->show_simulate = next_show_sim;
    EmitTrayUpdates(self, layout_changed);
    fl_method_call_respond_success(method_call, nullptr, nullptr);
  } else if (g_strcmp0(method, "showMainWindow") == 0) {
    ShowMainWindow(self);
    fl_method_call_respond_success(method_call, nullptr, nullptr);
  } else if (g_strcmp0(method, "quitApp") == 0) {
    fl_method_call_respond_success(method_call, nullptr, nullptr);
    QuitApp(self);
  } else if (g_strcmp0(method, "showIncomingPopup") == 0 ||
             g_strcmp0(method, "hideIncomingPopup") == 0 ||
             g_strcmp0(method, "playDtmfTone") == 0 ||
             g_strcmp0(method, "playHangupTone") == 0) {
    fl_method_call_respond_success(method_call, nullptr, nullptr);
  } else {
    fl_method_call_respond_not_implemented(method_call, nullptr);
  }
}

static const GDBusInterfaceVTable kSniVTable = {
    HandleSniMethodCall, HandleSniGetProperty, nullptr, {nullptr}};

static const GDBusInterfaceVTable kMenuVTable = {
    HandleMenuMethodCall, HandleMenuGetProperty, nullptr, {nullptr}};

LinuxDesktopBridge* linux_desktop_bridge_new(GtkApplication* app,
                                             GtkWindow* window, FlView* view) {
  auto* self = new LinuxDesktopBridge();
  self->app = app;
  self->window = window;

  if (app != nullptr) {
    g_application_hold(G_APPLICATION(app));
    self->app_held = true;
  }

  // Register Flutter MethodChannel
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  self->channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)), kChannelName,
      FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(
      self->channel, HandleFlutterMethodCall, self, nullptr);

  // Intercept window close to keep running in the system tray
  self->delete_handler_id = g_signal_connect(
      window, "delete-event", G_CALLBACK(OnWindowDeleteEvent), self);

  // Export KDE StatusNotifierItem + com.canonical.dbusmenu over session D-Bus
  g_autoptr(GError) err = nullptr;
  self->bus = g_bus_get_sync(G_BUS_TYPE_SESSION, nullptr, &err);
  if (self->bus != nullptr) {
    self->sni_node_info = g_dbus_node_info_new_for_xml(kSniIntrospectionXml,
                                                       nullptr);
    self->menu_node_info = g_dbus_node_info_new_for_xml(
        kDbusMenuIntrospectionXml, nullptr);

    if (self->sni_node_info != nullptr) {
      self->sni_reg_id = g_dbus_connection_register_object(
          self->bus, kSniObjectPath, self->sni_node_info->interfaces[0],
          &kSniVTable, self, nullptr, nullptr);
    }
    if (self->menu_node_info != nullptr) {
      self->menu_reg_id = g_dbus_connection_register_object(
          self->bus, kMenuObjectPath, self->menu_node_info->interfaces[0],
          &kMenuVTable, self, nullptr, nullptr);
    }

    // Re-register automatically if KDE Plasma / panel watcher restarts.
    self->watcher_watch_id = g_bus_watch_name_on_connection(
        self->bus, kWatcherBusName, G_BUS_NAME_WATCHER_FLAGS_NONE,
        OnWatcherAppeared, nullptr, self, nullptr);
    RegisterWithWatcher(self);
  }

  return self;
}

void linux_desktop_bridge_free(LinuxDesktopBridge* bridge) {
  if (bridge == nullptr) {
    return;
  }
  if (bridge->watcher_watch_id != 0) {
    g_bus_unwatch_name(bridge->watcher_watch_id);
    bridge->watcher_watch_id = 0;
  }
  if (bridge->bus != nullptr) {
    if (bridge->sni_reg_id != 0) {
      g_dbus_connection_unregister_object(bridge->bus, bridge->sni_reg_id);
      bridge->sni_reg_id = 0;
    }
    if (bridge->menu_reg_id != 0) {
      g_dbus_connection_unregister_object(bridge->bus, bridge->menu_reg_id);
      bridge->menu_reg_id = 0;
    }
    g_clear_object(&bridge->bus);
  }
  g_clear_pointer(&bridge->sni_node_info, g_dbus_node_info_unref);
  g_clear_pointer(&bridge->menu_node_info, g_dbus_node_info_unref);
  if (bridge->window != nullptr && bridge->delete_handler_id != 0) {
    g_signal_handler_disconnect(bridge->window, bridge->delete_handler_id);
    bridge->delete_handler_id = 0;
  }
  g_clear_object(&bridge->channel);
  if (bridge->app_held && bridge->app != nullptr) {
    g_application_release(G_APPLICATION(bridge->app));
    bridge->app_held = false;
  }
  delete bridge;
}
