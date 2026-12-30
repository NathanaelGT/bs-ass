import QtQuick
import "../../theme"

QtObject {
  id: root

  required property var panel
  required property var motion

  function rowAt(y) {
    let low = 0
    let high = panel.rowHeights.length - 1
    while (low < high) {
      const mid = Math.ceil((low + high) / 2)
      if (panel.rowOffsets[mid] <= y) {
        low = mid
      } else {
        high = mid - 1
      }
    }
    return low
  }

  function position() {
    const t = panel.target
    if (!panel.rowsKnown) {
      return t.contentY
    }
    if (panel.placing) {
      return panel.rowPosition
    }
    let index = -1
    for (let y = 0; y <= t.spacing + 1 && index < 0; y++) {
      index = t.indexAt(0, t.contentY + y)
    }
    if (index < 0 || index >= panel.rowHeights.length) {
      return panel.rowPosition
    }
    return panel.rowOffsets[index] + t.contentY - t.itemAtIndex(index).y
  }

  function moveTo(y) {
    const t = panel.target
    if (!panel.rowsKnown) {
      t.contentY = y
      return
    }
    const index = root.rowAt(y)
    panel.placing = true
    panel.rowPosition = y
    if (!t.itemAtIndex(index)) {
      t.positionViewAtIndex(index, ListView.Beginning)
    }
    const item = t.itemAtIndex(index)
    if (item) {
      t.contentY = item.y + y - panel.rowOffsets[index]
    }
    panel.placing = false
  }

  function syncPosition() {
    if (!panel.rowsKnown || panel.placing) {
      return
    }
    const y = root.position()
    panel.placing = true
    panel.rowPosition = y
    panel.placing = false
  }

  function followEnd() {
    if (panel.rowsKnown && !panel.dragActive && !motion.animating
      && root.position() > panel.maxScroll) {
      root.moveTo(panel.maxScroll)
    }
  }

  function snapping() {
    return panel.restStops.length > 0
  }

  function stopIndex(y) {
    const stops = panel.restStops
    let best = 0
    for (let i = 1; i < stops.length; i++) {
      if (Math.abs(stops[i] - y) < Math.abs(stops[best] - y)) {
        best = i
      }
    }
    return best
  }

  function nearestStop(y) {
    return panel.restStops[root.stopIndex(y)]
  }

  function settleToStop() {
    const t = panel.target
    if (!t || !root.snapping() || motion.stepAnim.running || motion.glideAnim.running) {
      return
    }
    const at = root.nearestStop(Math.max(0, Math.min(panel.maxScroll, root.position())))
    if (Math.abs(at - root.position()) < 0.5) {
      return
    }
    motion.reboundAnim.stop()
    panel.animTarget = at
    motion.stepAnim.to = at
    motion.stepAnim.restart()
  }

  function bump() {
    panel.hintOpacity = 1
    motion.fadeTimer.restart()
  }

  function overClamp(raw, base) {
    if (panel.listTarget && raw < 0) {
      return 0
    }
    const depth = Math.min(
      Theme.scrollOvershootCap, Math.abs(panel.vel) * Theme.scrollOvershootVelMs
    )
    let lo = -depth
    let hi = panel.maxScroll + depth
    if (base <= 0) {
      lo = 0
    } else if (raw < 0) {
      lo = -Math.min(depth, base)
    }
    if (base >= panel.maxScroll) {
      hi = panel.maxScroll
    } else if (raw > panel.maxScroll) {
      hi = panel.maxScroll + Math.min(depth, panel.maxScroll - base)
    }
    return Math.max(lo, Math.min(hi, raw))
  }

  function stepRunning() {
    return motion.stepAnim.running
  }

  function startRebound(pos) {
    motion.reboundAnim.to = Math.max(0, Math.min(panel.maxScroll, pos))
    motion.reboundAnim.restart()
  }

  function chainStopped() {
    root.healBounds()
  }

  function healBounds() {
    const t = panel.target
    if (!t || panel.dragActive) {
      return
    }
    const at = root.position()
    if (at < 0 || at > panel.maxScroll) {
      if (!motion.stepAnim.running && !motion.glideAnim.running
        && !motion.jumpAnim.running && !motion.reboundAnim.running
        && !motion.jumpFracAnim.running) {
        root.startRebound(at)
      }
      return
    }
    if (!motion.reboundAnim.running && panel.listTarget && !panel.rowsKnown
      && (t.contentY <= 0 || t.contentY >= panel.maxScroll)) {
      t.forceLayout()
      const first = t.contentY <= 0 ? t.itemAtIndex(0) : null
      if (first && Math.abs(first.y) > 1 && t.resetLayout !== undefined) {
        t.resetLayout()
      }
    }
  }

  function isNotchEvent(event) {
    const a = event.angleDelta.y
    const p = event.pixelDelta.y
    return event.phase === 0 && a !== 0 && a % 120 === 0 && Math.abs(p) * 8 === Math.abs(a)
  }
}
