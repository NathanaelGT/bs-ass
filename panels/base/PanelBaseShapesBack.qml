import QtQuick
import QtQuick.Shapes
import "../../theme"

Item {
  id: root

  required property var panel
  required property var geom
  required property var paths

  z: -1
  width: panel.width
  height: panel.height

  Item {
    id: connectionReveal

    z: -1

    readonly property bool clipped: (
      geom.liquidBottom < panel.dockY + Theme.panelWellBorderWidth
    )

    visible: (
      geom.growMode && !geom.wellMorph && !geom.trayStemSwitching
      && panel.stemPill !== null && geom.liquidTop > panel.stemPill.y
      && !panel.topDocked
    )
    width: panel.width
    height: connectionReveal.clipped
      ? Math.max(1, geom.liquidBottom) : panel.height
    layer.enabled: connectionReveal.clipped
    layer.samples: 4

    Shape {
      id: connectionFill

      width: panel.width
      height: panel.height
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        strokeColor: "transparent"
        fillGradient: LinearGradient {
          id: connectionShade

          readonly property real slabTop: geom.liquidTop - geom.liquidFeather
          readonly property real height: Math.max(1, geom.liquidKnee - slabTop)

          x1: 0
          y1: slabTop
          x2: 0
          y2: slabTop + height

          GradientStop {
            position: 0
            color: geom.liquidShade(connectionShade, connectionShade.slabTop)
          }
          GradientStop {
            position: 1
            color: geom.liquidShade(
              connectionShade, connectionShade.slabTop + connectionShade.height
            )
          }
        }

        PathSvg {
          path: paths.connectionFillPath()
        }
      }
    }
  }

  Rectangle {
    id: liquidGap

    z: -1

    readonly property real slabTop: (
      panel.stemPill ? Math.max(
        geom.liquidTop - geom.liquidFeather,
        panel.stemPill.y + panel.stemPill.height
      ) : 0
    )

    visible: (
      geom.growMode && !geom.wellMorph && !geom.trayStemSwitching
      && panel.stemPill !== null && geom.liquidAlpha > 0
      && geom.liquidTop > panel.stemPill.y && height > 0 && !panel.topDocked
    )
    x: panel.stemPill ? panel.stemPill.x : 0
    y: liquidGap.slabTop
    width: panel.stemPill ? panel.stemPill.width : 0
    height: Math.max(
      0, Math.min(panel.dockY, geom.liquidBottom) - liquidGap.slabTop
    )
    antialiasing: true
    gradient: Gradient {
      GradientStop {
        position: 0
        color: geom.liquidShade(liquidGap, liquidGap.slabTop)
      }
      GradientStop {
        position: geom.liquidStop(liquidGap, geom.liquidKnee)
        color: geom.liquidShade(liquidGap, geom.liquidKnee)
      }
      GradientStop {
        position: geom.liquidStop(liquidGap, geom.liquidTop)
        color: geom.liquidShade(liquidGap, geom.liquidTop)
      }
      GradientStop {
        position: 1
        color: geom.liquidShade(liquidGap, liquidGap.slabTop + liquidGap.height)
      }
    }
  }
}
