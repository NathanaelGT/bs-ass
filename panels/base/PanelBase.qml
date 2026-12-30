import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "../../theme"
import "../../components"
import "../../services"
import "../../components/scroll"

PanelBaseApi {
  id: root
  apiGeom: panelGeom
  apiPaths: panelPaths
  apiBehavior: behavior
  property var modelData

  property string panelName: ""
  property string align: "right"
  property bool pillWell: false
  property int horizontalOffset: (
    pillWell && align === "right"
      ? Math.round(Panels.statusRight(screenId) + contentOuterPad - width + edge) : 0
  )
  property string vertical: "top"
  property bool attached: true
  property bool concave: true
  property int topMargin: Theme.barThickness
  property int cardWidth: Theme.panelWidth + wellWidthBonus
  readonly property int wellWidthBonus: (
    pillWell ? 2 * (contentOuterPad + contentInset - contentPad) : 0
  )
  property int maxCardHeight: (
    (modelData ? modelData.height : 10000) - Theme.barThickness
    - Math.round(40 * Theme.scale)
  )
  property bool externalRequested: false
  property bool exclusiveFocus: false
  property bool exclusiveKeyboard: false
  property bool forceKeyboard: false
  property bool ownerFocused: false
  property bool typingActive: false
  property bool dismissOnBackdrop: true
  property bool autoFocusKeyCatcher: true
  property var cancelItem: null
  property bool animateCardHeight: false
  property bool animateCardWidth: false
  property bool stemEnabled: pillWell
  property var stemPill: pillWell ? Panels.pillRect(screenId, panelName) : null
  property real stemX: stemPill ? stemPill.x : 0
  property real stemWidth: stemPill ? stemPill.width : Theme.capsuleThickness
  property real stemProgress: 0
  property bool slideUnlocked: true
  property bool geometrySettled: true
  property size settledSize: Qt.size(0, 0)
  property color contentColor: pillWell ? Theme.panelWell : "transparent"
  property color contentBorderColor: (
    pillWell ? Theme.panelWellBorder : "transparent"
  )
  property int contentInset: pillWell ? 18 : 0
  property int contentOuterPad: pillWell ? 8 : contentPad
  property bool closePending: false
  property bool morphingOut: false
  property bool morphingIn: false
  property bool morphOwning: false
  property bool morphOutCard: false
  property var morphFreeze: null
  property real morphOutFrom: 1
  property int morphHandoffFrames: 0
  property real growT: 0
  property bool morphedAway: false
  property real neckFrom: 0
  readonly property bool growTarget: panelGeom.growTarget
  readonly property real barGapLeft: panelGeom.barGapLeft
  readonly property real barGapRight: panelGeom.barGapRight
  readonly property var pillDrainState: panelGeom.pillDrainState
  readonly property var cardRect: panelGeom.cardRect
  readonly property bool morphActive: panelGeom.morphActive
  property SmoothScroll scrollDriver: surface.scrollerDriver
  readonly property Flickable scrollerItem: surface.scrollerItem
  default property alias cardData: surface.cardData
  property alias headerData: surface.headerData
  property alias overlayData: surface.overlayData
  property alias gutterData: surface.gutterData

  signal opened
  signal scrolled
  signal keyPressed(var event)
  signal keyReleased(var event)
  signal cancelRequested
  signal contentClicked(var globalPos)

  property bool openedFired: false

  function maybeOpened() {
    if (root.openedFired) {
      return
    }
    root.openedFired = true
    if (root.autoFocusKeyCatcher) {
      keyCatcher.forceActiveFocus()
    }
    root.opened()
  }

  function lerp(from, to, t) {
    return from + (to - from) * t
  }

  function clamp01(value) {
    return Math.max(0, Math.min(1, value))
  }

  function smoothstep(value) {
    const t = root.clamp01(value)
    return t * t * (3 - 2 * t)
  }

  function easeOut(value) {
    const t = root.clamp01(value)
    return 1 - (1 - t) * (1 - t)
  }

  function ensureVisible(y, height, margin) {
    scrollApi.ensureVisible(y, height, margin)
  }

  function ensureVisibleItem(item, margin) {
    scrollApi.ensureVisibleItem(item, margin)
  }

  function scrollToTop() {
    scrollApi.scrollToTop()
  }

  function focusKeyCatcher() {
    keyCatcher.forceActiveFocus()
  }

  function disarmExitClose() {
    behavior.disarmExitClose()
  }

  function hitCancelTarget(lx, ly) {
    return scrollApi.hitCancelTarget(lx, ly)
  }

  function targetPressAt(lx, ly) {
    scrollApi.targetPressAt(lx, ly)
  }

  function testDispatch(x, y) {
    return scrollApi.testDispatch(x, y)
  }

  function testRect() {
    return scrollApi.testRect()
  }

  property var host: Panels.hostFor(screenId)
  parent: host ? host.contentItem : null
  anchors.fill: parent
  z: morphingOut ? 2 : requested ? 1 : 0
  readonly property string screenId: modelData ? modelData.name : ""
  readonly property int edge: (
    screenId === "eDP-1"
      ? Theme.cardRadius
      : Theme.barMargin + (attached ? Theme.menuRightInset : 0)
  )
  readonly property bool requested: (
    panelName === "" ? externalRequested
      : (Panels.panel === panelName && Panels.screenName === screenId)
  )
  property string trackedScreenId: ""
  property bool surfaceUnmapped: true

  onScreenIdChanged: behavior.screenIdChanged()

  property bool open: false
  property string windowAtOpen: ""
  property string workspaceAtOpen: ""
  property bool exitCloseArmed: false
  property bool cardHovered: false
  property bool popupOpen: false
  property bool captureEscape: false
  property bool dragActive: false
  property bool dragClosePending: false
  readonly property bool exitCloseActive: open && dismissOnBackdrop && !root.dragActive
  readonly property bool exitCloseHold: (
    cardHovered || Panels.barHoverScreen === screenId || popupOpen || root.dragActive
    || (root.scrollDriver ? root.scrollDriver.dragActive : false)
    || (root.typingActive && root.ownerFocused)
  )
  readonly property bool keepOpen: (
    exitCloseHold || (root.scrollDriver ? root.scrollDriver.animating : false)
  )

  readonly property bool shown: requested || behavior.closeDelay.running || morphingOut
  visible: panelName !== "" || shown

  readonly property Region hostMask: masks.hostMask
  readonly property int hostLayer: (
    !shown || surfaceUnmapped ? WlrLayer.Top
      : morphingOut ? WlrLayer.Overlay
        : (morphingIn || morphOwning) && !topDocked ? WlrLayer.Top
          : exclusiveFocus || topDocked ? WlrLayer.Overlay : WlrLayer.Top
  )
  readonly property int hostKeyboardFocus: (
    !root.shown ? WlrKeyboardFocus.None
      : (root.exclusiveFocus || root.exclusiveKeyboard)
        && (root.ownerFocused || root.forceKeyboard)
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
  )

  readonly property int shadowPad: Theme.shadowPad
  readonly property int contentPad: Math.round(14 * Theme.scale)
  readonly property bool topDocked: attached && Hypr.fullscreen(screenId)
  readonly property int dockY: topDocked ? 0 : Theme.barThickness
  readonly property int cornerRadius: (
    attached ? Math.min(Theme.cardRadius, edge) : Theme.cardRadius
  )
  readonly property int headerHeight: surface.headerColumnItem.implicitHeight
  property int fixedCardHeight: 0
  property int cardHeight: (
    fixedCardHeight > 0 ? Math.min(fixedCardHeight, maxCardHeight)
      : Math.min(
        surface.bodyColumnItem.implicitHeight
          + (root.headerHeight > 0 ? root.headerHeight + Theme.gap : 0)
          + contentPad + contentOuterPad + contentInset,
        maxCardHeight
      )
  )

  Behavior on cardHeight {
    enabled: root.animateCardHeight && root.geometrySettled
    NumberAnimation {
      duration: 110
      easing.type: Easing.OutCubic
    }
  }

  Behavior on cardWidth {
    enabled: root.animateCardWidth && root.geometrySettled
    NumberAnimation {
      duration: 110
      easing.type: Easing.OutCubic
    }
  }

  onGrowTargetChanged: behavior.syncGrow()
  onGrowTChanged: behavior.growTChanged()
  onBarGapLeftChanged: behavior.publishBarJoin()
  onBarGapRightChanged: behavior.publishBarJoin()
  onPillDrainStateChanged: behavior.pillDrainChanged()
  onRequestedChanged: behavior.requestedChanged()
  onOpenChanged: behavior.openChanged()
  onDragActiveChanged: behavior.dragActiveChanged()
  onExitCloseHoldChanged: behavior.exitCloseHoldChanged()
  onKeepOpenChanged: behavior.keepOpenChanged()
  onShownChanged: behavior.shownChanged()
  onCardHeightChanged: behavior.cardHeightChanged()
  onCardWidthChanged: behavior.cardWidthChanged()
  onCardRectChanged: behavior.cardRectChanged()
  onGeometrySettledChanged: behavior.geometrySettledChanged()

  readonly property int cardX: (
    align === "center"
      ? Math.round((width - cardWidth) / 2) + horizontalOffset
      : align === "left" ? edge + horizontalOffset
        : width - cardWidth - edge + horizontalOffset
  )
  readonly property int restingY: (
    vertical === "center"
      ? Math.round(((modelData ? modelData.height : 0) - cardHeight) / 2)
      : topMargin
  )
  readonly property int contentWidth: cardWidth - contentOuterPad * 2
  readonly property int contentInnerWidth: contentWidth - contentInset * 2
  readonly property real contentHeight: surface.bodyColumnItem.implicitHeight
  readonly property real viewportHeight: surface.scrollerItem.height
  readonly property real viewportY: surface.scrollerItem.y
  readonly property real scrollY: surface.scrollerItem.contentY

  Component.onCompleted: {
    root.trackedScreenId = root.screenId
    if (requested) {
      behavior.beginOpen()
    }
  }

  PanelBaseGeometry {
    id: panelGeom

    panel: root
  }

  PanelBaseScrollApi {
    id: scrollApi

    panel: root
    surface: surface
  }

  PanelBasePaths {
    id: panelPaths

    panel: root
    geom: panelGeom
  }

  PanelBaseBehavior {
    id: behavior

    panel: root
    geom: panelGeom
  }

  PanelBaseLinks {
    id: links

    panel: root
    geom: panelGeom
    behavior: behavior
    keyCatcherWindow: keyCatcher.Window.window
  }

  PanelBaseMasks {
    id: masks

    panel: root
    clipFrameY: surface.y
    visualY: surface.visualItem ? surface.visualItem.y : 0
  }

  MouseArea {
    id: backdrop

    anchors.fill: parent
    onClicked: if (root.dismissOnBackdrop && !root.popupOpen) {
      Panels.close()
    }
    onWheel: event => {
      if (root.open && !root.popupOpen && root.scrollDriver) {
        root.scrollDriver.wheel(event)
      }
      event.accepted = true
    }
  }

  PanelBaseSurface {
    id: surface

    panel: root
    geom: panelGeom
    behavior: behavior
    maskSource: shapes.riseMask
  }

  PanelBaseShapesBack {
    id: shapesBack

    panel: root
    geom: panelGeom
    paths: panelPaths
  }

  PanelBaseShapes {
    id: shapes

    panel: root
    geom: panelGeom
    paths: panelPaths
    visual: surface.visualItem
    contentFrame: surface.contentFrameItem
  }

  Item {
    id: keyCatcher

    anchors.fill: parent
    focus: root.autoFocusKeyCatcher
    Keys.onPressed: event => {
      if (event.key === Qt.Key_Escape && event.isAutoRepeat) {
        event.accepted = true
      } else if (event.key === Qt.Key_Escape && !root.popupOpen && !root.captureEscape) {
        Panels.close()
        event.accepted = true
      } else if (event.key === Qt.Key_Escape && (root.popupOpen || root.captureEscape)) {
        root.keyPressed(event)
        if (!event.accepted) {
          Panels.close()
          event.accepted = true
        }
      } else {
        root.keyPressed(event)
      }
    }
    Keys.onReleased: event => root.keyReleased(event)
  }
}
