import QtQuick
import "../../theme"

Item {
  id: root

  property Flickable target: null
  property int step: Math.round(60 * Theme.scale)
  property int hideDelay: 800
  property real hintOpacity: 0
  property real pendingPx: 0
  property real animTarget: 0
  property real vel: 0
  property int glideDir: 0
  property real lastWheelMs: 0
  property bool dragActive: false
  readonly property bool animating: motion.animating
  property int dragIndex: -1
  property real jumpFraction: 0
  property bool jumpArmed: false
  property real lastFraction: 0
  property var snapStops: []
  property real snapSlack: 0
  property int snapRows: 2
  property real pendingRows: 0

  property var rowHeights: []
  property real rowPosition: 0
  property bool placing: false
  readonly property bool listTarget: (
    target !== null && target.positionViewAtIndex !== undefined
  )
  readonly property bool rowsKnown: listTarget && rowHeights.length > 0
  readonly property var rowOffsets: {
    const out = [0]
    for (let i = 0; i < root.rowHeights.length; i++) {
      out.push(out[i] + root.rowHeights[i] + root.target.spacing)
    }
    return out
  }
  readonly property real contentLength: (
    !target ? 0
      : root.rowsKnown ? root.rowOffsets[root.rowHeights.length] - target.spacing
        : target.contentHeight
  )

  readonly property real maxScroll: target ? Math.max(0, root.contentLength - target.height) : 0
  readonly property real visibleFrac: (
    target && root.contentLength > 0 ? Math.min(1, target.height / root.contentLength) : 1
  )
  property real listFraction: 0
  readonly property real scrollFraction: (
    root.listTarget && !root.rowsKnown ? root.listFraction
      : (root.maxScroll > 0
        ? Math.max(0, Math.min(1, (root.rowsKnown ? root.rowPosition : target.contentY)
          / root.maxScroll)) : 0)
  )
  readonly property real thumbHeight: (
    Math.max(Math.round(28 * Theme.scale), root.height * root.visibleFrac)
  )
  readonly property real thumbTravel: Math.max(0, root.height - root.thumbHeight)
  readonly property real thumbY: root.thumbTravel * root.scrollFraction
  readonly property var restStops: {
    const out = []
    for (let i = 0; i < root.snapStops.length; i++) {
      if (root.snapStops[i] <= root.maxScroll + 0.5) {
        out.push(root.snapStops[i])
      }
    }
    if (out.length > 0 && out[out.length - 1] < root.maxScroll - root.snapSlack - 0.5) {
      out.push(root.maxScroll)
    }
    return out
  }

  function rowAt(y) {
    return positioner.rowAt(y)
  }

  function position() {
    return positioner.position()
  }

  function moveTo(y) {
    positioner.moveTo(y)
  }

  function syncPosition() {
    positioner.syncPosition()
  }

  function followEnd() {
    positioner.followEnd()
  }

  function snapping() {
    return positioner.snapping()
  }

  function stopIndex(y) {
    return positioner.stopIndex(y)
  }

  function nearestStop(y) {
    return positioner.nearestStop(y)
  }

  function settleToStop() {
    positioner.settleToStop()
  }

  function bump() {
    positioner.bump()
  }

  function overClamp(raw, base) {
    return positioner.overClamp(raw, base)
  }

  function stepRunning() {
    return positioner.stepRunning()
  }

  function startRebound(pos) {
    positioner.startRebound(pos)
  }

  function chainStopped() {
    positioner.chainStopped()
  }

  function healBounds() {
    positioner.healBounds()
  }

  function isNotchEvent(event) {
    return positioner.isNotchEvent(event)
  }

  function wheel(event) {
    input.wheel(event)
  }

  function trackVelocity(movePx) {
    input.trackVelocity(movePx)
  }

  function startGlide() {
    input.startGlide()
  }

  function notch(delta) {
    input.notch(delta)
  }

  function syncStep() {
    input.syncStep()
  }

  function snap() {
    input.snap()
  }

  function currentFraction() {
    return input.currentFraction()
  }

  function updateListFraction() {
    input.updateListFraction()
  }

  function applyFraction(frac) {
    input.applyFraction(frac)
  }

  function positionTo(frac) {
    input.positionTo(frac)
  }

  function beginDrag() {
    input.beginDrag()
  }

  function jumpTo(frac) {
    input.jumpTo(frac)
  }

  onContentLengthChanged: Qt.callLater(root.followEnd)

  onRowPositionChanged: if (!root.placing) {
    root.moveTo(root.rowPosition)
  }

  onJumpFractionChanged: if (root.jumpArmed) {
    root.applyFraction(root.jumpFraction)
  }

  Connections {
    target: root.target

    function onContentYChanged() {
      root.syncPosition()
      root.updateListFraction()
      root.bump()
    }

    function onContentHeightChanged() {
      if (root.rowsKnown) {
        return
      }
      root.updateListFraction()
      root.healBounds()
    }
  }

  Behavior on hintOpacity {
    NumberAnimation {
      duration: 180
    }
  }

  SmoothScrollPosition {
    id: positioner

    panel: root
    motion: motion
  }

  SmoothScrollInput {
    id: input

    panel: root
    motion: motion
    pos: positioner
  }

  SmoothScrollMotion {
    id: motion

    panel: root
    pos: positioner
    input: input
  }
}
