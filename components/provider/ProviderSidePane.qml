import QtQuick
import "../../theme"
import ".."
import "../scroll"

Rectangle {
  id: root

  property int panePad: 0
  property int rowHeaderTop: 0
  property int toolbarHeight: 0
  property int rowHeight: 0
  property int rowGap: 0
  property int rowStride: 0
  property int rowViewportHeight: 0
  property string listHeader: ""
  property bool showList: false
  property var sideRows: []
  property var sideStops: []
  property int selectedIndex: -1
  property string placeholderText: ""

  readonly property real scrollY: sideFlick ? sideFlick.contentY : 0

  signal rowClicked(int index)
  signal rowDoubleClicked(int index)

  function resetScroll() {
    sideScroll.snap()
    sideFlick.contentY = 0
  }

  function ensureVisible(index) {
    if (index < 0 || index >= root.sideRows.length) {
      return
    }
    const rowTop = index * root.rowStride
    const maxY = Math.max(0, sideFlick.contentHeight - sideFlick.height)
    let target = sideFlick.contentY
    if (rowTop < target) {
      target = rowTop
    } else if (rowTop + root.rowHeight > target + sideFlick.height) {
      target = rowTop + root.rowHeight - sideFlick.height
    }
    sideScroll.snap()
    sideFlick.contentY = Math.max(0, Math.min(maxY, target))
  }

  radius: Theme.rowRadius
  color: Theme.surface
  antialiasing: true
  clip: true

  Item {
    id: leftHeader

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.leftMargin: root.panePad
    anchors.rightMargin: root.panePad
    anchors.topMargin: root.rowHeaderTop
    height: root.toolbarHeight

    SectionLabel {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      label: root.listHeader
    }

    Text {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      visible: root.showList
      text: root.sideRows.length
      color: Theme.overlay
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
    }
  }

  MouseArea {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: leftHeader.bottom
    anchors.bottom: parent.bottom
    visible: root.showList
    acceptedButtons: Qt.NoButton
    onWheel: event => {
      sideScroll.wheel(event)
      event.accepted = true
    }
  }

  Flickable {
    id: sideFlick

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: leftHeader.bottom
    anchors.leftMargin: root.panePad
    anchors.rightMargin: root.panePad
    height: root.rowViewportHeight
    visible: root.showList
    contentWidth: width
    contentHeight: Math.max(height, sideCol.implicitHeight)
    boundsBehavior: Flickable.StopAtBounds
    interactive: false
    clip: true

    Column {
      id: sideCol

      width: sideFlick.width
      spacing: root.rowGap

      Repeater {
        model: root.showList ? root.sideRows : []

        delegate: Rectangle {
          id: sideRow

          required property var modelData
          required property int index

          readonly property bool selected: root.selectedIndex === sideRow.index
          readonly property string trailingText: sideRow.modelData.trailing === undefined
            || sideRow.modelData.trailing === null
            ? ""
            : String(sideRow.modelData.trailing)

          width: sideCol.width
          height: root.rowHeight
          radius: Theme.chipRadius
          color: sideRow.selected || sideMouse.containsMouse
            ? Theme.surfaceHigh
            : "transparent"
          antialiasing: true

          Rectangle {
            id: dot

            visible: sideRow.modelData.dot === true
            anchors.left: parent.left
            anchors.leftMargin: Theme.chipPadX
            anchors.verticalCenter: parent.verticalCenter
            width: visible ? Math.round(7 * Theme.scale) : 0
            height: width
            radius: width / 2
            color: sideRow.modelData.color ? sideRow.modelData.color : Theme.overlay
          }

          Text {
            anchors.left: parent.left
            anchors.leftMargin: Theme.chipPadX
              + (sideRow.modelData.dot === true
                ? Math.round(7 * Theme.scale) + Math.round(6 * Theme.scale)
                : 0)
            anchors.right: trailing.left
            anchors.rightMargin: Math.round(4 * Theme.scale)
            anchors.verticalCenter: parent.verticalCenter
            text: String(sideRow.modelData.title)
            color: sideRow.selected ? Theme.primary : Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.weight: sideRow.selected ? Font.Medium : Font.Normal
            elide: Text.ElideRight
            maximumLineCount: 1
          }

          Text {
            id: trailing

            anchors.right: chevron.left
            anchors.rightMargin: trailingText.length > 0 ? Math.round(4 * Theme.scale) : 0
            anchors.verticalCenter: parent.verticalCenter
            text: trailingText
            color: Theme.overlay
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
          }

          Icon {
            id: chevron

            anchors.right: parent.right
            anchors.rightMargin: Theme.chipPadX
            anchors.verticalCenter: parent.verticalCenter
            visible: sideRow.selected
            name: "chevron-right"
            color: Theme.primary
            font.pixelSize: Math.round(11 * Theme.scale)
          }

          MouseArea {
            id: sideMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.rowClicked(sideRow.index)
            onDoubleClicked: root.rowDoubleClicked(sideRow.index)
          }
        }
      }
    }
  }

  SmoothScroll {
    id: sideScroll

    target: sideFlick
    snapStops: root.sideStops
    snapRows: 2
    anchors.fill: sideFlick
  }

  ScrollGutter {
    track: sideScroll
    x: root.width - Theme.scrollThumbStrip
    y: sideFlick.y
    height: sideFlick.height
  }

  Text {
    anchors.centerIn: parent
    width: parent.width - root.panePad * 2
    visible: !root.showList
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.Wrap
    text: root.placeholderText
    color: Theme.overlay
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeSmall
  }
}
