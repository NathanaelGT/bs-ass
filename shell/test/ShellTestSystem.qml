import QtQuick
import Quickshell
import "../../services"
import "../../services/battery"
import "../../services/notifications"

QtObject {
  id: root

  function lockPreview(open: string): bool {
    if (!TestDriver.active) {
      return false
    }
    if (open === "true") {
      LockState.openPreview()
    } else if (open === "false") {
      LockState.closePreview()
    } else {
      LockState.togglePreview()
    }
    return LockState.previewActive
  }

  function lockAttempt(password: string): string {
    if (!TestDriver.active) {
      return "disabled"
    }
    return LockState.testAttempt(password)
  }

  function lockState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    return LockState.testState()
  }

  function polkitShow(screen: string): string {
    if (!TestDriver.active) {
      return "disabled"
    }
    return Polkit.testShow(screen)
  }

  function polkitHide(): string {
    if (!TestDriver.active) {
      return "disabled"
    }
    return Polkit.testHide()
  }

  function polkitFail(): string {
    if (!TestDriver.active) {
      return "disabled"
    }
    return Polkit.testFail()
  }

  function polkitState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("polkit")
    return JSON.stringify({
      enabled: true,
      active: Polkit.active,
      fake: Polkit.fakeActive,
      registered: Polkit.agent.isRegistered,
      targetScreen: Polkit.targetScreen,
      pinScreen: Polkit.pinScreen,
      panel: panel && panel.open ? panel.testState() : null
    })
  }

  function brightnessState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    return JSON.stringify(Brightness.testState())
  }

  function idleState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    return JSON.stringify({
      enabled: true,
      loaded: IdleConfig.loaded,
      configEnabled: IdleConfig.enabled,
      idleSeconds: IdleConfig.idleSeconds,
      stages: IdleConfig.stages,
      detected: Idle.detected,
      manual: Idle.manual,
      idle: Notifs.idle,
      dimmed: Brightness.dimmed,
      preDim: Brightness.preDim,
      brightness: Brightness.level,
      chainRunning: IdleEngine.running,
      chainApplied: IdleEngine.applied,
      chainElapsed: Math.round(IdleEngine.elapsedSeconds()),
      chainArmed: IdleConfig.testArm !== null,
      locked: LockState.sessionLocked,
      lockedStartSeconds: IdleConfig.lockedStartSeconds,
      audioPlaying: IdleEngine.audioPlaying,
      mediaHold: IdleEngine.mediaHold,
      caffeine: IdleEngine.caffeine,
      noLock: IdleEngine.noLock
    })
  }

  function idleArm(idleSeconds: int, dimSeconds: int, dpmsSeconds: int, lockSeconds: int): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const overrides = {}
    if (dimSeconds > 0) {
      overrides["dim"] = dimSeconds
    }
    if (dpmsSeconds > 0) {
      overrides["dpms"] = dpmsSeconds
    }
    if (lockSeconds > 0) {
      overrides["lock"] = lockSeconds
    }
    const ok = IdleConfig.arm(idleSeconds > 0 ? idleSeconds : 0, overrides)
    return JSON.stringify({
      enabled: true,
      armed: ok,
      idleSeconds: IdleConfig.idleSeconds,
      stages: IdleConfig.stages
    })
  }

  function idleDisarm(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const ok = IdleConfig.disarm()
    return JSON.stringify({
      enabled: true,
      disarmed: ok,
      idleSeconds: IdleConfig.idleSeconds,
      stages: IdleConfig.stages
    })
  }

  function idleDimRoundTrip(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const state = Brightness.testRoundTrip()
    state.enabled = true
    return JSON.stringify(state)
  }
}
