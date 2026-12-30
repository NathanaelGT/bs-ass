import QtQuick
import Quickshell
import "../../services"
import "../../services/music"
import "../../services/notifications"

QtObject {
  id: root

  property var host

  function enabled(): bool {
    return TestDriver.active
  }

  function setActive(enabled: bool): bool {
    TestDriver.active = enabled
    return TestDriver.active
  }

  function workState(): string {
    return JSON.stringify({
      active: TestDriver.active,
      watchFiles: Quickshell.watchFiles
    })
  }

  function reloadError(): string {
    return JSON.stringify({
      error: host.lastReloadError
    })
  }

  function setWatchFiles(state: bool): bool {
    if (!TestDriver.active) {
      return false
    }
    Quickshell.watchFiles = state
    return Quickshell.watchFiles
  }

  function iconIndex(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    return JSON.stringify({
      theme: ThemeIcons.themeName(),
      loaded: ThemeIcons.loaded,
      scanDone: ThemeIcons.scanDone,
      count: Object.keys(ThemeIcons.names).length,
      scanning: ThemeIcons.scanning,
      firefox: ThemeIcons.has("firefox"),
      terminal: ThemeIcons.has("utilities-terminal")
    })
  }

  function appIcon(appId: string): string {
    if (!TestDriver.active) {
      return "{}"
    }
    const panel = TestDriver.panel("launcher")
    if (!panel) {
      return "{}"
    }
    const app = DesktopEntries.byId(appId)
    return JSON.stringify({
      icon: app && app.icon ? app.icon : "",
      resolved: app ? panel.testAppIcon(app, appId) : ""
    })
  }

  function appimageState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    return JSON.stringify({
      indexLoaded: AppImages.indexLoaded,
      resolved: Object.keys(AppImages.resolved).length,
      queued: AppImages.queue.length,
      available: AppImages.available.length,
      paths: AppImages.available.map(function (a) {
        return a.path
      })
    })
  }

  function reloadNow(hard: bool): bool {
    if (!TestDriver.active) {
      return false
    }
    if (LockState.sessionLocked) {
      return false
    }
    host.lastReloadError = ""
    Quickshell.reload(hard === true)
    return true
  }

  function beginWork(): string {
    TestDriver.active = true
    host.suppressReloadPopup = true
    host.lastReloadError = ""
    host.workToast("normal", "opencode", "test mode on")
    return JSON.stringify({
      active: TestDriver.active,
      watchFiles: Quickshell.watchFiles
    })
  }

  function endWork(): string {
    host.suppressReloadPopup = false
    TestDriver.active = false
    host.workToast("low", "opencode", "testing done — all yours")
    return JSON.stringify({
      active: TestDriver.active,
      watchFiles: Quickshell.watchFiles
    })
  }

  function openVolume(screen: string): bool {
    if (!TestDriver.active) {
      return false
    }
    Panels.open("volume", screen ? screen : "eDP-1")
    return true
  }

  function closePanel(): bool {
    if (!TestDriver.active) {
      return false
    }
    Panels.close()
    return true
  }

  function dashState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("dashboard")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    return panel.testDashState()
  }

  function dashPick(index: int): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("dashboard")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testDashPick(index)
  }

  function dashPlayerOpen(): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("dashboard")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testDashPlayerOpen()
  }

  function dashMonth(delta: int): string {
    if (!TestDriver.active) {
      return ""
    }
    const panel = TestDriver.panel("dashboard")
    if (!panel || !panel.open) {
      return ""
    }
    return panel.testDashMonth(delta)
  }

  function clockAltTime(enabled: bool): bool {
    if (!TestDriver.active) {
      return false
    }
    ClockState.showAltTime = enabled
    return ClockState.showAltTime
  }

  function musicPillState(screen: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const pill = TestDriver.panel("musicPill", screen)
    if (!pill) {
      return "{\"enabled\":true,\"found\":false}"
    }
    return JSON.stringify({
      enabled: true,
      screen: screen,
      showTitle: pill.showTitle,
      showingTitle: pill.showingTitle,
      merged: pill.merged,
      x: pill.x,
      width: pill.width,
      playing: Mpd.state === "play"
    })
  }

  function bellPillState(screen: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const pill = TestDriver.panel("bellPill", screen)
    if (!pill) {
      return "{\"enabled\":true,\"found\":false}"
    }
    const banner = TestDriver.panel("banner", screen)
    return JSON.stringify({
      enabled: true,
      screen: screen,
      glyph: pill.glyphName,
      count: pill.count,
      unread: pill.unread,
      badgeOpacity: pill.badgeOpacity,
      x: pill.x,
      width: pill.width,
      iconDock: banner ? banner.iconDock : 0,
      bannerScreen: pill.bannerScreen,
      phase: Notifs.bannerPhase
    })
  }

  function clockPillState(screen: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const pill = TestDriver.panel("clockPill", screen)
    if (!pill) {
      return "{\"enabled\":true,\"found\":false}"
    }
    return JSON.stringify({
      enabled: true,
      screen: screen,
      opacity: pill.clockOpacity,
      x: pill.x,
      merged: pill.merged
    })
  }

  function osdState(screen: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const target = screen && screen.length > 0 ? screen : "eDP-1"
    const item = TestDriver.osd(target)
    if (!item) {
      return JSON.stringify({
        enabled: true,
        found: false,
        pin: Osd.pinScreen,
        pinHeld: Osd.pinHeld
      })
    }
    return JSON.stringify({
      enabled: true,
      found: true,
      screen: item.screenId,
      shown: item.shown,
      exiting: item.exiting,
      slide: item.slide,
      y: item.cardY,
      width: item.cardWidth,
      height: item.osdHeight,
      maskWidth: item.maskWidth,
      maskHeight: item.maskHeight,
      windowVisible: item.visible,
      pin: Osd.pinScreen,
      pinHeld: Osd.pinHeld,
      osdVisible: Osd.visible
    })
  }

  function osdShow(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    Osd.show("volume-3", "50%", 0.5, true)
    return JSON.stringify({
      enabled: true,
      focused: Hypr.focusedScreenName,
      pin: Osd.pinScreen
    })
  }

  function osdShowOn(screen: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    Osd.show("volume-3", "50%", 0.5, true, screen)
    return JSON.stringify({
      enabled: true,
      focused: Hypr.focusedScreenName,
      pin: Osd.pinScreen,
      target: screen
    })
  }

  function switcherState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("window-switcher")
    if (!panel) {
      return JSON.stringify({
        enabled: true,
        open: false
      })
    }
    return JSON.stringify({
      enabled: true,
      open: panel.open,
      screen: panel.screenId,
      selected: panel.selected,
      count: panel.items.length,
      items: panel.items.map(function (t) {
        return {
          address: t.address,
          title: panel.displayName(t)
        }
      })
    })
  }

  function switcherStep(): string {
    if (!TestDriver.active) {
      return "false"
    }
    Panels.cycle("window-switcher", "eDP-1")
    return "true"
  }
}
