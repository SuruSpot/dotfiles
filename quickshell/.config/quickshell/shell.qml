//@ pragma UseQApplication
//@ pragma Env QT_QPA_PLATFORMTHEME=gtk3
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QSG_RENDER_LOOP=threaded
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

import Quickshell
import Quickshell.Io
import QtQuick
import "bar"
import "app-launcher"
import "notifications"
import "theme-switcher"
import "wallpaper"
import "osd"
import "monitor-manager"
import "power-menu"
import "weather-popup"
import "components"

Scope {
  ThemeSwitcher { id: ts }
  Bar { theme: ts.theme }
  WifiPanel { theme: ts.theme }
  MediaCard { theme: ts.theme }
  PowerMenu { theme: ts.theme }
  NotesDrawer { theme: ts.theme }
  LibraryDashboard { theme: ts.theme }
  AppLauncher { theme: ts.theme }
  NotificationPopup { theme: ts.theme }
  WallpaperManager { theme: ts.theme }
  OSD { theme: ts.theme }
  MonitorManager { theme: ts.theme }
  WeatherPanel { theme: ts.theme }
}
