import QtQuick
import "../../theme"
import "../../components"
import "../../services"
import "../../components/scroll"

Item {
  id: root

  required property var panel
  required property var geom
  required property var behavior
  required property var maskSource

  property alias cardData: content.cardData
  property alias headerData: content.headerData
  property alias overlayData: content.overlayData
  property alias gutterData: content.gutterData
  readonly property Item visualItem: visual
  readonly property Item contentFrameItem: content
  readonly property Flickable scrollerItem: content.scrollerItem
  readonly property SmoothScroll scrollerDriver: content.scrollerDriver
  readonly property Item contentClipItem: content.contentClipItem
  readonly property Item bodyColumnItem: content.bodyColumnItem
  readonly property Item headerColumnItem: content.headerColumnItem

  x: 0
  y: panel.attached ? panel.dockY : 0
  width: panel.width
  height: panel.attached ? panel.height - panel.dockY : panel.height
  clip: panel.attached && !geom.growActive
  visible: panel.shown

  Item {
    id: concaveLead

    readonly property real slideFrac: (
      visual.height > panel.shadowPad
        ? Math.max(
          0,
          Math.min(
            1, (visual.y + visual.height) / (visual.height - panel.shadowPad)
          )
        ) : 1
    )
    readonly property real reveal: (
      Math.max(0, Math.min(1, (concaveLead.slideFrac - 0.1) / 0.25))
    )

    x: panel.cardX - panel.cornerRadius
    y: 0
    width: panel.cardWidth + panel.cornerRadius * 2
    height: panel.cornerRadius
    clip: true
    visible: (
      panel.attached && panel.concave && panel.cornerRadius > 0 && concaveLead.reveal > 0
      && geom.surfaceShown && !geom.growActive
    )
    opacity: concaveLead.reveal
    layer.enabled: true
    layer.samples: 4

    BarSurface {
      surfaceColor: Theme.base
      edgeMargin: panel.cornerRadius
      cornerRadius: panel.cornerRadius
      leftCornerMax: geom.barGapLeft / 2
      rightCornerMax: geom.barGapRight / 2
      barWidth: panel.cardWidth
      barHeight: panel.cardHeight
      width: parent.width
      height: panel.cardHeight
    }
  }

  Item {
    id: morphCard

    readonly property var fromRect: (
      geom.growActive ? geom.cardRect : geom.morphFromRect
    )
    readonly property var toRect: (
      panel.morphingOut && !geom.growActive ? geom.morphToRect : geom.cardRect
    )
    readonly property real boxLeft: (
      Math.min(fromRect.x, toRect.x) - panel.shadowPad - panel.cornerRadius
    )
    readonly property real boxTop: (
      Math.min(fromRect.y, toRect.y) - root.y
      - (geom.growActive ? 0 : panel.shadowPad)
    )
    readonly property real boxRight: (
      Math.max(fromRect.x + fromRect.width, toRect.x + toRect.width)
      + panel.shadowPad + panel.cornerRadius
    )
    readonly property real boxBottom: (
      Math.max(fromRect.y + fromRect.height, toRect.y + toRect.height)
      - root.y + panel.shadowPad
    )

    visible: (
      geom.growActive && geom.growH > 0 || panel.morphOwning || panel.morphingIn
      || (panel.morphingOut && panel.morphOutCard && !Panels.morphReleased)
    )
    opacity: panel.morphingIn ? 0.001 : 1
    x: morphCard.boxLeft
    y: morphCard.boxTop
    width: morphCard.boxRight - morphCard.boxLeft
    height: morphCard.boxBottom - morphCard.boxTop
    layer.enabled: true
    layer.samples: 4

    Item {
      id: morphShape

      anchors.fill: parent
      visible: false

      BarSurface {
        x: geom.morphX - panel.cornerRadius - morphCard.x
        y: geom.morphY - root.y - morphCard.y
        width: geom.morphW + panel.cornerRadius * 2
        height: geom.morphH
        surfaceColor: Theme.base
        edgeMargin: panel.cornerRadius
        cornerRadius: (
          !(geom.growActive ? geom.cardRect : geom.morphToRect).concave ? 0
            : geom.growActive ? Math.min(
              panel.cornerRadius * geom.growP * geom.growP, geom.morphH / 2
            ) : panel.cornerRadius
        )
        bottomRadius: (
          geom.growActive
            ? Math.min(panel.cornerRadius, geom.morphH / 2) : panel.cornerRadius
        )
        leftCornerMax: geom.barGapLeft / 2
        rightCornerMax: geom.barGapRight / 2
        barWidth: geom.morphW
        barHeight: geom.morphH
      }
    }

    PanelShadow {
      shadowSource: morphShape
    }

    Rectangle {
      visible: geom.wellMorph
      x: geom.morphX + panel.contentOuterPad - morphCard.x
      y: geom.morphY - root.y - morphCard.y
      width: Math.max(0, geom.morphW - panel.contentOuterPad * 2)
      height: Math.max(0, geom.morphH - panel.contentOuterPad)
      radius: Theme.rowRadius
      topLeftRadius: geom.wellCornerRadius(false)
      topRightRadius: geom.wellCornerRadius(true)
      color: panel.contentColor
      antialiasing: true
    }
  }

  Item {
    id: visual

    x: panel.cardX - panel.shadowPad
    y: (
      geom.cardDeployed || geom.growMode && panel.shown
        ? (panel.attached ? -panel.shadowPad : panel.restingY - panel.shadowPad)
        : -height
    )
    width: panel.cardWidth + panel.shadowPad * 2
    height: panel.cardHeight + panel.shadowPad * 2
    layer.enabled: true
    layer.samples: 4

    onYChanged: if (visual.y <= -visual.height + 0.5) {
      behavior.finishClose()
    }

    Behavior on y {
      enabled: (
        (!panel.open || panel.slideUnlocked) && !panel.morphingIn
        && !panel.morphingOut && !panel.morphOwning
      )
      NumberAnimation {
        duration: 147 * Panels.animSlowdown
        easing.type: Easing.OutCubic
      }
    }

    HoverHandler {
      onHoveredChanged: {
        if (!hovered && behavior.cardResizeGrace.running) {
          panel.exitCloseArmed = false
        }
        panel.cardHovered = hovered
      }
    }

    BarSurface {
      id: concaveSurface

      x: panel.shadowPad - panel.cornerRadius
      y: panel.shadowPad
      width: panel.cardWidth + panel.cornerRadius * 2
      height: panel.cardHeight
      surfaceColor: Theme.base
      edgeMargin: panel.cornerRadius
      cornerRadius: panel.cornerRadius
      leftCornerMax: geom.barGapLeft / 2
      rightCornerMax: geom.barGapRight / 2
      barWidth: panel.cardWidth
      barHeight: panel.cardHeight
      visible: false
    }

    Rectangle {
      id: roundedSurface

      x: panel.shadowPad
      y: panel.shadowPad
      width: panel.cardWidth
      height: panel.cardHeight
      radius: panel.cornerRadius
      topLeftRadius: panel.attached ? 0 : panel.cornerRadius
      topRightRadius: panel.attached ? 0 : panel.cornerRadius
      color: Theme.base
      antialiasing: true
      visible: false
    }

    PanelShadow {
      visible: geom.surfaceShown
      shadowSource: panel.attached && panel.concave ? concaveSurface : roundedSurface
    }

    MouseArea {
      anchors.fill: parent
      onClicked: if (panel.dismissOnBackdrop && !panel.popupOpen) {
        Panels.close()
      }
    }

    PanelBaseContent {
      id: content

      panel: root.panel
      geom: root.geom
      clipFrame: root
      visual: visual
      maskSource: root.maskSource
    }
  }
}
