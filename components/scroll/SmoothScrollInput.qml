import QtQuick
import "../../theme"

QtObject {
  id: root

  required property var panel
  required property var motion
  required property var pos

  function wheel(event) {
    const t = panel.target
    if (!t || panel.maxScroll <= 0) {
      return
    }
    panel.jumpArmed = false
    motion.jumpFracAnim.stop()
    motion.endSeek.stop()
    if (pos.isNotchEvent(event)) {
      root.notch(event.angleDelta.y)
      return
    }
    if (event.pixelDelta.y !== 0) {
      panel.pendingPx = 0
      motion.reboundAnim.stop()
      motion.stepAnim.stop()
      motion.glideAnim.stop()
      motion.jumpAnim.stop()
      const before = pos.position()
      const applied = pos.overClamp(before - event.pixelDelta.y, before)
      pos.moveTo(applied)
      root.trackVelocity(applied - before)
      if (applied < 0 || applied > panel.maxScroll) {
        pos.startRebound(applied)
      }
      pos.bump()
      return
    }
    root.notch(event.angleDelta.y)
  }

  function trackVelocity(movePx) {
    if (movePx === 0) {
      return
    }
    const now = Date.now()
    const dt = panel.lastWheelMs > 0
      ? Math.min(now - panel.lastWheelMs, Theme.scrollVelocityWindowMs)
      : Theme.scrollVelocityWindowMs
    panel.lastWheelMs = now
    const dir = movePx > 0 ? 1 : -1
    if (dir !== panel.glideDir) {
      panel.vel = 0
      panel.glideDir = dir
    }
    const instV = Math.abs(movePx) / Math.max(dt, 1)
    panel.vel += (instV - panel.vel) * Theme.scrollVelocityBlend
    motion.glideArm.restart()
  }

  function startGlide() {
    panel.lastWheelMs = 0
    const t = panel.target
    if (!t || panel.maxScroll <= 0 || panel.vel < Theme.scrollGlideMinVelocity) {
      panel.vel = 0
      pos.settleToStop()
      return
    }
    const base = motion.stepAnim.running ? panel.animTarget : pos.position()
    const cap = t.height * Theme.scrollGlideMaxFrac
    const extra = Math.max(
      -cap, Math.min(cap, panel.vel * panel.glideDir * Theme.scrollGlideTauMs)
    )
    const want = pos.snapping()
      ? pos.nearestStop(base + extra) : pos.overClamp(base + extra, base)
    panel.vel = 0
    if (Math.abs(want - base) < 1) {
      return
    }
    motion.reboundAnim.stop()
    motion.glideAnim.stop()
    motion.stepAnim.stop()
    panel.animTarget = want
    motion.glideAnim.to = want
    motion.glideAnim.restart()
  }

  function notch(delta) {
    if (!panel.target || panel.maxScroll <= 0 || delta === 0) {
      return
    }
    pos.bump()
    motion.glideAnim.stop()
    motion.jumpAnim.stop()
    const stepPx = -delta * panel.step * Theme.scrollMultiplier / 120
    panel.pendingPx += stepPx
    if (pos.snapping()) {
      panel.pendingRows += -delta * panel.snapRows / 120
    }
    root.trackVelocity(stepPx)
    root.syncStep()
  }

  function syncStep() {
    const base = motion.stepAnim.running ? panel.animTarget : pos.position()
    if (pos.snapping()) {
      panel.pendingPx = 0
      const rows = panel.pendingRows < 0
        ? Math.ceil(panel.pendingRows) : Math.floor(panel.pendingRows)
      panel.pendingRows -= rows
      const stops = panel.restStops
      const at = stops[Math.max(
        0, Math.min(stops.length - 1, pos.stopIndex(base) + rows)
      )]
      if (rows === 0 || at === base) {
        return
      }
      motion.reboundAnim.stop()
      motion.glideAnim.stop()
      motion.stepAnim.stop()
      panel.animTarget = at
      motion.stepAnim.to = at
      motion.stepAnim.restart()
      return
    }
    const want = pos.overClamp(base + panel.pendingPx, base)
    panel.pendingPx = 0
    if (want === base) {
      if ((base < 0 || base > panel.maxScroll)
        && !motion.stepAnim.running && !motion.glideAnim.running) {
        pos.startRebound(base)
      }
      return
    }
    motion.reboundAnim.stop()
    motion.glideAnim.stop()
    motion.stepAnim.stop()
    panel.animTarget = want
    motion.stepAnim.to = want
    motion.stepAnim.restart()
  }

  function snap() {
    panel.pendingPx = 0
    panel.pendingRows = 0
    panel.vel = 0
    panel.lastWheelMs = 0
    panel.jumpArmed = false
    motion.glideArm.stop()
    motion.glideAnim.stop()
    motion.stepAnim.stop()
    motion.jumpAnim.stop()
    motion.jumpFracAnim.stop()
    motion.reboundAnim.stop()
    motion.endSeek.stop()
  }

  function currentFraction() {
    if (panel.listTarget && !panel.rowsKnown) {
      return panel.listFraction
    }
    return panel.maxScroll > 0
      ? Math.max(0, Math.min(1, pos.position() / panel.maxScroll)) : 0
  }

  function updateListFraction() {
    const t = panel.target
    if (!panel.listTarget || panel.rowsKnown || t.count <= 1) {
      return
    }
    if (t.contentY <= 0) {
      panel.listFraction = 0
      return
    }
    const last = t.itemAtIndex(t.count - 1)
    if (last && last.y + last.height <= t.contentY + t.height + 0.5) {
      panel.listFraction = 1
      return
    }
    let index = -1
    for (let y = 1; y < 48 && index < 0; y += 4) {
      index = t.indexAt(0, t.contentY + y)
    }
    if (index >= 0) {
      panel.listFraction = index / (t.count - 1)
    }
  }

  function applyFraction(frac) {
    const t = panel.target
    const f = Math.max(0, Math.min(1, frac))
    panel.lastFraction = f
    if (!panel.listTarget || panel.rowsKnown) {
      pos.moveTo(f * panel.maxScroll)
      return
    }
    if (t.count <= 0) {
      return
    }
    if (f >= 1) {
      panel.dragIndex = -1
      const last = t.itemAtIndex(t.count - 1)
      if (last) {
        t.contentY = Math.max(
          0, Math.min(panel.maxScroll, last.y + last.height - t.height)
        )
        return
      }
      t.positionViewAtIndex(t.count - 1, ListView.Visible)
      motion.endSeek.restart()
      return
    }
    const index = Math.round(f * (t.count - 1))
    if (index === panel.dragIndex) {
      return
    }
    panel.dragIndex = index
    t.positionViewAtIndex(index, ListView.Beginning)
  }

  function positionTo(frac) {
    if (!panel.target) {
      return
    }
    root.snap()
    root.applyFraction(frac)
    pos.bump()
  }

  function beginDrag() {
    root.snap()
    panel.dragIndex = -1
  }

  function jumpTo(frac) {
    const t = panel.target
    if (!t || frac === null || frac === undefined || panel.maxScroll <= 0) {
      return
    }
    root.snap()
    panel.dragIndex = -1
    pos.bump()
    const target = Math.max(0, Math.min(1, frac))
    if (!panel.listTarget || panel.rowsKnown) {
      panel.animTarget = target * panel.maxScroll
      motion.jumpAnim.to = panel.animTarget
      motion.jumpAnim.restart()
      return
    }
    panel.jumpArmed = false
    panel.jumpFraction = root.currentFraction()
    panel.jumpArmed = true
    motion.jumpFracAnim.from = panel.jumpFraction
    motion.jumpFracAnim.to = target
    motion.jumpFracAnim.restart()
  }
}
