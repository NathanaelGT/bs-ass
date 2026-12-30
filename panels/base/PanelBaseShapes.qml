import QtQuick
import QtQuick.Shapes
import "../../theme"

Item {
  id: root

  required property var panel
  required property var geom
  required property var paths
  required property var visual
  required property var contentFrame

  readonly property Item riseMask: contentRiseMask

  Shape {
    id: connectionOutline

    visible: (
      geom.growMode && !geom.wellMorph && !geom.trayStemSwitching
      && panel.stemPill !== null && geom.liquidTop > panel.stemPill.y
      && !panel.topDocked
    )
    opacity: geom.contentOpacity * (1 - geom.liquidAlpha)
    width: panel.width
    height: panel.height
    layer.enabled: visible
    layer.samples: 4

    ShapePath {
      fillColor: "transparent"
      strokeColor: panel.contentBorderColor
      strokeWidth: Theme.panelWellBorderWidth

      PathSvg {
        path: paths.connectionPath()
      }
    }
  }

  Shape {
    id: morphWellOutline

    visible: geom.morphWellDrawn
    width: panel.width
    height: panel.height
    layer.enabled: visible
    layer.samples: 4

    ShapePath {
      fillColor: "transparent"
      strokeColor: panel.contentBorderColor
      strokeWidth: Theme.panelWellBorderWidth

      PathSvg {
        path: paths.morphWellPath()
      }
    }
  }

  Shape {
    id: neckShape

    visible: (
      (geom.wellMorph || geom.trayStemSwitching) && geom.neck > 0.001
      && !panel.topDocked
    )
    opacity: panel.smoothstep(geom.neck / 0.35)
    width: panel.width
    height: panel.height
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
      strokeColor: "transparent"
      fillGradient: LinearGradient {
        x1: 0
        y1: panel.stemPill ? panel.stemPill.y + panel.stemPill.height : 0
        x2: 0
        y2: panel.dockY
        GradientStop {
          position: 0
          color: panel.stemPill ? Qt.tint(
            panel.stemPill.color,
            Qt.rgba(
              panel.contentColor.r,
              panel.contentColor.g,
              panel.contentColor.b,
              panel.contentColor.a * geom.neck
            )
          ) : panel.contentColor
        }
        GradientStop {
          position: 1
          color: panel.contentColor
        }
      }

      PathSvg {
        path: neckShape.visible ? paths.neckPath(true) : ""
      }
    }

    ShapePath {
      fillColor: "transparent"
      strokeColor: panel.contentBorderColor
      strokeWidth: Theme.panelWellBorderWidth

      PathSvg {
        path: neckShape.visible ? paths.neckPath(false) : ""
      }
    }
  }

  Item {
    id: contentRiseMask

    visible: false
    width: contentFrame.width
    height: contentFrame.height
    layer.enabled: geom.contentRise > 0

    Shape {
      x: -visual.x - contentFrame.x
      y: -contentFrame.visualTop - contentFrame.clipTop
      width: panel.width
      height: panel.height
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        strokeColor: "transparent"
        fillGradient: LinearGradient {
          x1: 0
          y1: panel.dockY - geom.contentRise
          x2: 0
          y2: panel.dockY
          GradientStop {
            position: 0
            color: "transparent"
          }
          GradientStop {
            position: 1
            color: "white"
          }
        }

        PathSvg {
          path: paths.contentRisePath()
        }
      }
    }

    Rectangle {
      y: Math.max(0, contentFrame.dockLocal)
      width: parent.width
      height: Math.max(0, parent.height - y)
      color: "white"
    }
  }
}
