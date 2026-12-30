import QtQuick
import Quickshell
import Quickshell.Io
import "../services"
import "../services/audio"
import "../services/battery"
import "../services/notifications"

IpcHandler {
  id: root

  target: "shell"

  function setIdle(state: bool): void {
    Idle.manual = state
  }

  function setLocked(state: bool): void {
    Notifs.locked = state
  }

  function lock(): void {
    LockState.requestLock()
  }

  function setCaffeine(state: bool): void {
    IdleEngine.caffeine = state
  }

  function caffeine(): bool {
    return IdleEngine.caffeine
  }

  function setNoLock(state: bool): void {
    IdleEngine.noLock = state
  }

  function noLock(): bool {
    return IdleEngine.noLock
  }

  function locked(): bool {
    return LockState.sessionLocked
  }

  function wakeScreen(): void {
    LockState.wakeScreen()
  }

  function toggleSlowPanels(): real {
    Panels.animSlowdown = Panels.animSlowdown === 1 ? 10 : 1
    return Panels.animSlowdown
  }

  function launcher(): void {
    Panels.toggle("launcher", Hypr.focusedScreenName)
  }

  function power(): void {
    Panels.toggle("power", Hypr.focusedScreenName)
  }

  function dashboard(): void {
    Panels.toggle("dashboard", Hypr.focusedScreenName)
  }

  function network(): void {
    Panels.toggle("network", Hypr.focusedScreenName)
  }

  function bluetooth(): void {
    Panels.toggle("bluetooth", Hypr.focusedScreenName)
  }

  function devices(): void {
    Panels.toggle("devices", Hypr.focusedScreenName)
  }

  function volumePanel(): void {
    Panels.toggle("volume", Hypr.focusedScreenName)
  }

  function battery(): void {
    Panels.toggle("battery", Hypr.focusedScreenName)
  }

  function music(): void {
    Panels.toggle("music", Hypr.focusedScreenName)
  }

  function notifications(): void {
    Panels.toggle("notifications", Hypr.focusedScreenName)
  }

  function windowSwitcher(): void {
    Panels.cycle("window-switcher", Hypr.focusedScreenName)
  }

  function explorer(): void {
    Panels.toggle("explorer", Hypr.focusedScreenName)
  }

  function explorerReveal(path: string): void {
    Panels.explorerReveal = path
    Panels.open("explorer", Panels.panel === "explorer"
      ? Panels.screenName : Hypr.focusedScreenName)
  }

  function close(): void {
    Panels.close()
  }

  function reload(): bool {
    if (LockState.sessionLocked) {
      return false
    }
    Quickshell.reload(false)
    return true
  }

  function volumeUp(): void {
    Audio.changeVolume(0.05)
    showVolume()
  }

  function volumeDown(): void {
    Audio.changeVolume(-0.05)
    showVolume()
  }

  function volumeMute(): void {
    Audio.toggleMute()
    showVolume()
  }

  function micMute(): void {
    Audio.toggleMicMute()
    Osd.show(
      Audio.micMuted ? "microphone-off" : "microphone",
      Audio.micMuted ? "Muted" : "Unmuted",
      -1
    )
  }

  function brightnessUp(): void {
    Brightness.change(0.05)
  }

  function brightnessDown(): void {
    Brightness.change(-0.05)
  }

  function extBrightnessUp(): void {
    Brightness.changeExt(0.02)
  }

  function extBrightnessDown(): void {
    Brightness.changeExt(-0.02)
  }

  function mediaPlayPause(): void {
    if (Media.active) {
      Media.active.togglePlaying()
    }
  }

  function mediaNext(): void {
    if (Media.active) {
      Media.active.next()
    }
  }

  function mediaPrevious(): void {
    if (Media.active) {
      Media.active.previous()
    }
  }

  function mediaToggleAll(): void {
    Media.toggleAll()
  }

  function screenshotRegion(): void {
    Screenshot.region()
  }

  function screenshotWindow(): void {
    Screenshot.activeWindow()
  }

  function screenshotMonitor(): void {
    Screenshot.focusedMonitor()
  }

  function screenshotAll(): void {
    Screenshot.allMonitors()
  }

  function screenshotAnnotate(): void {
    Screenshot.annotate()
  }

  function notificationsClear(): void {
    Notifs.dismissAll()
  }

  function showVolume(): void {
    const glyph = Audio.muted || Audio.volume <= 0
      ? "volume-off"
      : Audio.volume < 0.34
        ? "volume-1"
        : Audio.volume < 0.67
          ? "volume-2"
          : "volume-3"
    Osd.show(glyph, Math.round(Audio.volume * 100) + "%", Audio.muted ? 0 : Audio.volume, true)
  }

  function showBrightness(): void {
    Osd.show(
      Brightness.level > 0.5 ? "sun-high" : "sun-low",
      Math.round(Brightness.level * 100) + "%",
      Brightness.level, false, Brightness.lastTouchedScreen
    )
  }
}
