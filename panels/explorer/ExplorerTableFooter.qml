import QtQuick
import "../../theme"
import "../../components"

Item {
  id: root

  property var host: null

  Rectangle {
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 1
    color: Theme.surfaceHigher
  }

  Text {
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    text: host.tableRangeText()
    color: Theme.overlay
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeSmall
  }

  Spinner {
    anchors.right: tablePager.left
    anchors.rightMargin: Math.round(8 * Theme.scale)
    anchors.verticalCenter: parent.verticalCenter
    width: Math.round(14 * Theme.scale)
    height: width
    visible: host.tableLoading
  }

  Row {
    id: tablePager

    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    spacing: Math.round(2 * Theme.scale)

    IconButton {
      name: "chevron-left"
      size: Math.round(26 * Theme.scale)
      opacity: host.tablePage > 0 ? 1 : 0.35
      onClicked: {
        if (host.tablePage > 0) {
          host.goTablePage(host.tablePage - 1)
        }
      }
    }

    Repeater {
      model: host.tableCursor ? [] : host.tablePageButtons()

      delegate: Rectangle {
        id: pageButton

        required property int modelData

        width: Math.max(height, pageLabel.implicitWidth + Math.round(12 * Theme.scale))
        height: Math.round(26 * Theme.scale)
        radius: height / 2
        color: (
          pageButton.modelData === host.tablePage
            ? Theme.primary
            : (
              pageButtonArea.containsMouse && pageButton.modelData >= 0
                ? Theme.surfaceHigh
                : "transparent"
            )
        )

        Text {
          id: pageLabel

          anchors.centerIn: parent
          text: pageButton.modelData < 0 ? "…" : host.formatCount(pageButton.modelData + 1)
          color: pageButton.modelData === host.tablePage ? Theme.onAccent : Theme.text
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
        }

        MouseArea {
          id: pageButtonArea

          anchors.fill: parent
          enabled: pageButton.modelData >= 0
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: host.goTablePage(pageButton.modelData)
        }
      }
    }

    Text {
      visible: host.tableCursor
      height: Math.round(26 * Theme.scale)
      verticalAlignment: Text.AlignVCenter
      text: "Page " + host.formatCount(host.tablePage + 1)
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
    }

    IconButton {
      name: "chevron-right"
      size: Math.round(26 * Theme.scale)
      opacity: host.tableHasMore ? 1 : 0.35
      onClicked: {
        if (host.tableHasMore) {
          host.goTablePage(host.tablePage + 1)
        }
      }
    }
  }
}
