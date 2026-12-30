import QtQuick
import "../../theme"

QtObject {
  id: root

  required property var panel
  required property var surface

  function ensureVisible(y, height, margin) {
    root.surface.scrollerDriver.snap()
    const viewH = root.surface.scrollerItem.height
    const maxY = Math.max(0, root.surface.scrollerItem.contentHeight - viewH)
    const pad = margin === undefined ? Math.round(8 * Theme.scale) : margin
    let target = root.surface.scrollerItem.contentY
    if (y - pad < target) {
      target = y - pad
    } else if (y + height + pad > target + viewH) {
      target = y + height + pad - viewH
    }
    root.surface.scrollerItem.contentY = Math.max(0, Math.min(maxY, target))
  }

  function ensureVisibleItem(item, margin) {
    const p = item.mapToItem(root.surface.scrollerItem.contentItem, 0, 0)
    root.ensureVisible(p.y, item.height, margin)
  }

  function scrollToTop() {
    root.surface.scrollerDriver.snap()
    root.surface.scrollerItem.contentY = 0
  }

  function hitCancelTarget(lx, ly) {
    const target = root.panel.cancelItem
    if (!target) {
      return false
    }
    const point = target.mapToItem(root.surface.contentClipItem, 0, 0)
    return (
      point && lx >= point.x && lx <= point.x + target.width
      && ly >= point.y && ly <= point.y + target.height
    )
  }

  function targetPressAt(lx, ly) {
    const target = root.panel.cancelItem
    if (!target) {
      return
    }
    const point = target.mapToItem(root.surface.contentClipItem, 0, 0)
    if (point) {
      target.testPressAt(lx - point.x, ly - point.y)
    }
  }

  function testDispatch(x, y) {
    if (!root.panel.cancelItem) {
      return "idle"
    }
    const origin = root.surface.contentClipItem.mapToItem(null, 0, 0)
    if (root.hitCancelTarget(x - origin.x, y - origin.y)) {
      root.targetPressAt(x - origin.x, y - origin.y)
      return "passthrough"
    }
    root.panel.cancelRequested()
    return "cancelled"
  }

  function testRect() {
    const point = root.surface.visualItem.mapToItem(null, 0, 0)
    if (!point) {
      return null
    }
    return {
      x: point.x,
      y: point.y,
      width: root.surface.visualItem.width,
      height: root.surface.visualItem.height
    }
  }
}
