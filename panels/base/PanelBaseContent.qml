import QtQuick
import QtQuick.Effects
import "../../theme"
import "../../components"
import "../../services"
import "../../components/scroll"

Item {
  id: root

  required property var panel
  required property var geom
  required property var clipFrame
  required property var visual
  required property var maskSource

  default property alias cardData: bodyColumn.data
  property alias headerData: headerColumn.data
  property alias overlayData: overlayArea.data
  property alias gutterData: gutterStrip.data
  readonly property Flickable scrollerItem: scroller
  readonly property SmoothScroll scrollerDriver: scrollerScroll
  readonly property Item contentClipItem: contentClip
  readonly property Item bodyColumnItem: bodyColumn
  readonly property Item headerColumnItem: headerColumn

  readonly property real visualTop: clipFrame.y + visual.y
  readonly property real growInset: geom.growActive ? panel.contentOuterPad : 0
  readonly property real clipLeft: (
    geom.growActive ? Math.max(0, panel.cardX + geom.wellLeft - visual.x)
      : geom.morphActive ? Math.max(0, geom.morphX - visual.x) : 0
  )
  readonly property real clipTop: (
    geom.morphActive
      ? Math.max(0, geom.morphY - geom.contentRise - root.visualTop) : 0
  )
  readonly property real dockLocal: panel.dockY - root.visualTop - root.clipTop
  readonly property real clipRight: (
    geom.growActive
      ? Math.min(visual.width, panel.cardX + geom.wellRight - visual.x)
      : geom.morphActive
        ? Math.min(visual.width, geom.morphX + geom.morphW - visual.x)
        : visual.width
  )
  readonly property real clipBottom: (
    geom.morphActive
      ? Math.min(
        visual.height, geom.morphY + geom.morphH - root.growInset - root.visualTop
      )
      : visual.height
  )

  x: root.clipLeft
  y: root.clipTop
  width: Math.max(0, root.clipRight - root.clipLeft)
  height: Math.max(0, root.clipBottom - root.clipTop)
  clip: geom.morphActive
  opacity: geom.contentOpacity
  layer.enabled: geom.contentRise > 0
  layer.effect: MultiEffect {
    maskEnabled: true
    maskSource: root.maskSource
    maskSpreadAtMin: 1
    maskThresholdMin: 0.5
  }

  Item {
    id: contentSource

    x: -root.x
    y: -root.y
    width: visual.width
    height: visual.height

    Item {
      id: contentClip

      x: panel.shadowPad
      y: panel.shadowPad
      width: panel.cardWidth
      height: panel.cardHeight
      clip: true
      transform: Translate {
        y: geom.growShift
      }

      Rectangle {
        visible: panel.contentColor.a > 0 && !(geom.wellMorph && !geom.surfaceShown)
        x: geom.wellLeft
        y: -geom.growShift
        width: Math.max(0, geom.wellRight - geom.wellLeft)
        height: Math.max(0, geom.wellBottom)
        radius: Theme.rowRadius
        topLeftRadius: geom.growMode ? geom.sideTopCorner(-1) : radius
        topRightRadius: geom.growMode ? geom.sideTopCorner(1) : radius
        color: panel.contentColor
        antialiasing: true
      }

      Rectangle {
        id: liquid

        readonly property real slabTop: (
          Math.max(geom.liquidTop - geom.liquidFeather, panel.dockY)
        )

        visible: (
          geom.growMode && panel.stemPill !== null && geom.liquidAlpha > 0
          && geom.liquidDepth > 0 && !panel.topDocked
        )
        x: geom.wellLeft
        y: liquid.slabTop - panel.dockY - geom.growShift
        width: Math.max(1, geom.wellRight - geom.wellLeft)
        height: Math.max(
          1, Math.max(panel.dockY + geom.wellBottom, geom.liquidBottom) - liquid.slabTop
        )
        bottomLeftRadius: Math.min(
          geom.sideBottomCorner(-1), width / 2, height / 2
        )
        bottomRightRadius: Math.min(geom.sideBottomCorner(1), width / 2, height / 2)
        antialiasing: true
        gradient: Gradient {
          GradientStop {
            position: 0
            color: geom.liquidShade(liquid, liquid.slabTop)
          }
          GradientStop {
            position: geom.liquidStop(liquid, geom.liquidKnee)
            color: geom.liquidShade(liquid, geom.liquidKnee)
          }
          GradientStop {
            position: geom.liquidStop(liquid, geom.liquidTop)
            color: geom.liquidShade(liquid, geom.liquidTop)
          }
          GradientStop {
            position: 1
            color: geom.liquidShade(liquid, liquid.slabTop + liquid.height)
          }
        }
      }

      MouseArea {
        anchors.fill: parent
        onWheel: event => {
          if (panel.open && !panel.popupOpen && panel.scrollDriver) {
            panel.scrollDriver.wheel(event)
          }
          event.accepted = true
        }
      }

      MouseArea {
        anchors.fill: parent
        onPressed: mouse => {
          panel.contentClicked(mapToItem(null, mouse.x, mouse.y))
          mouse.accepted = false
        }
      }

      Flickable {
        id: scroller

        anchors.left: contentClip.left
        anchors.right: contentClip.right
        anchors.bottom: contentClip.bottom
        anchors.leftMargin: panel.contentOuterPad + panel.contentInset
        anchors.rightMargin: panel.contentOuterPad + panel.contentInset
        anchors.bottomMargin: panel.contentOuterPad + panel.contentInset
        anchors.top: headerArea.visible ? headerArea.bottom : contentClip.top
        anchors.topMargin: headerArea.visible ? Theme.gap : panel.contentPad
        contentWidth: width
        contentHeight: bodyColumn.implicitHeight
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        interactive: false
        clip: true
        layer.enabled: true
        layer.effect: MultiEffect {
          maskEnabled: true
          maskSource: scrollerMask
        }
        onContentYChanged: panel.scrolled()

        Column {
          id: bodyColumn

          width: scroller.width
          spacing: Theme.gap
        }
      }

      MouseArea {
        id: topShield

        anchors.left: contentClip.left
        anchors.right: contentClip.right
        anchors.top: contentClip.top
        anchors.bottom: scroller.top
        visible: !panel.popupOpen
        onPressed: mouse => panel.contentClicked(mapToItem(null, mouse.x, mouse.y))
        onClicked: if (panel.dismissOnBackdrop && !panel.popupOpen) {
          Panels.close()
        }
        onWheel: event => {
          if (panel.open && !panel.popupOpen && panel.scrollDriver) {
            panel.scrollDriver.wheel(event)
          }
          event.accepted = true
        }
      }

      MouseArea {
        id: bottomShield

        anchors.left: contentClip.left
        anchors.right: contentClip.right
        anchors.top: scroller.bottom
        anchors.bottom: contentClip.bottom
        visible: !panel.popupOpen
        onPressed: mouse => panel.contentClicked(mapToItem(null, mouse.x, mouse.y))
        onClicked: if (panel.dismissOnBackdrop && !panel.popupOpen) {
          Panels.close()
        }
        onWheel: event => {
          if (panel.open && !panel.popupOpen && panel.scrollDriver) {
            panel.scrollDriver.wheel(event)
          }
          event.accepted = true
        }
      }

      Item {
        id: headerArea

        anchors.top: contentClip.top
        anchors.left: contentClip.left
        anchors.right: contentClip.right
        anchors.topMargin: panel.contentPad
        anchors.leftMargin: panel.contentOuterPad + panel.contentInset
        anchors.rightMargin: panel.contentOuterPad + panel.contentInset
        height: panel.headerHeight
        visible: panel.headerHeight > 0
        clip: true

        Column {
          id: headerColumn

          width: parent.width
          spacing: Theme.gap
        }
      }

      TopCutCorners {
        visible: panel.contentColor.a > 0 && panel.scrollY > 0
        x: scroller.x
        y: scroller.y
        width: scroller.width
        color: panel.contentColor
        z: 100
      }

      Item {
        id: scrollerMask

        x: scroller.x
        y: scroller.y
        width: scroller.width
        height: scroller.height
        visible: false
        layer.enabled: true

        Rectangle {
          anchors.fill: parent
          radius: Theme.rowRadius
          color: "white"
          antialiasing: true
        }
      }

      SmoothScroll {
        id: scrollerScroll

        target: scroller
        anchors.fill: scroller
      }

      Item {
        id: overlayArea

        anchors.fill: parent
        z: 10
      }

      MouseArea {
        anchors.fill: parent
        visible: panel.cancelItem !== null && panel.cancelItem !== undefined
        hoverEnabled: true
        propagateComposedEvents: true
        cursorShape: (
          containsMouse && panel.hitCancelTarget(mouseX, mouseY)
            ? Qt.IBeamCursor : Qt.ArrowCursor
        )
        onPressed: mouse => {
          if (panel.hitCancelTarget(mouse.x, mouse.y)) {
            mouse.accepted = false
          }
        }
        onClicked: mouse => {
          if (panel.hitCancelTarget(mouse.x, mouse.y)) {
            mouse.accepted = false
            return
          }
          panel.cancelRequested()
        }
      }
    }

    Item {
      id: gutterStrip

      x: panel.shadowPad + panel.cardWidth
        - Math.max(Theme.scrollThumbStrip, panel.contentOuterPad + panel.contentInset)
      y: panel.shadowPad
      width: Theme.scrollThumbStrip
      height: panel.cardHeight
      transform: Translate {
        y: geom.growShift
      }

      ScrollGutter {
        track: scrollerScroll

        y: scroller.y
        height: scroller.height
      }
    }
  }
}
