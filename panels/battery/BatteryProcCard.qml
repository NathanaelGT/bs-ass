import QtQuick
import "../../theme"
import "../../components"

Column {
  id: root

  signal filterChanged(string text)
  signal escapeRequested
  signal menuRequested(var item, real x, real y)
  signal sortKeyChosen(string key)
  signal groupToggleChosen(int key)
  signal bodyTargetChanged

  property var listModel: null
  property var procCols: []
  property string procSort: "mem"
  property bool procAsc: false
  property bool procFiltered: false
  property var procRaw: []
  property var procTarget: []
  property var procFill: null
  property int procMax: 40
  property int maxCardHeight: 0
  property int contentPad: 0
  property int contentOuterPad: 0
  property int contentInset: 0
  property int powerHeaderHeight: 0
  property int statGridHeight: 0
  property real contentWidth: 0

  property alias filterText: filterInput.text
  property alias filterCursor: filterInput.cursorPosition

  readonly property bool filterActive: filterInput.activeFocus
  readonly property Item filterBox: procFilterBox
  readonly property var procBodyItem: procBody
  readonly property var bodyAnimItem: bodyAnim

  function windowFocused() {
    return filterInput.Window.window !== null
      && filterInput.Window.window.activeFocusItem === filterInput
  }

  function focusFilter() {
    filterInput.forceActiveFocus()
    filterInput.cursorPosition = filterInput.text.length
  }

  function releaseFilterFocus() {
    filterInput.focus = false
  }

  function setFilterText(text) {
    filterInput.text = text
  }

  function setFilterCursor(position) {
    filterInput.cursorPosition = position
  }

  function itemAt(row) {
    return procList.itemAtIndex(row)
  }

  width: root.contentWidth
  spacing: 0

  Rectangle {
    id: procFilterBox

    x: parent.width - width
    width: Math.round(150 * Theme.scale)
    height: Math.round(20 * Theme.scale)
    radius: height / 2
    bottomLeftRadius: 0
    bottomRightRadius: 0
    color: Theme.surface

    Icon {
      id: filterIcon

      anchors.left: parent.left
      anchors.leftMargin: Math.round(7 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      name: "search"
      color: filterInput.activeFocus ? Theme.primary : Theme.overlay
      font.pixelSize: Math.round(11 * Theme.scale)
    }

    TextInput {
      id: filterInput

      anchors.left: filterIcon.right
      anchors.leftMargin: Math.round(5 * Theme.scale)
      anchors.right: parent.right
      anchors.rightMargin: Math.round(7 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
      clip: true
      verticalAlignment: TextInput.AlignVCenter
      onTextChanged: root.filterChanged(text)
      Keys.onEscapePressed: root.escapeRequested()

      Text {
        anchors.fill: parent
        visible: filterInput.text === ""
        text: "Filter…"
        color: Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        verticalAlignment: TextInput.AlignVCenter
      }
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.IBeamCursor
      onClicked: filterInput.forceActiveFocus()
    }

    Rectangle {
      anchors.fill: parent
      radius: parent.radius
      color: "transparent"
      border.width: Math.round(1 * Theme.scale)
      border.color: Theme.primary
      visible: filterInput.activeFocus
    }
  }

  Rectangle {
    id: procCard

    width: parent.width
    radius: Theme.cardRadius
    topRightRadius: 0
    color: Theme.surface
    antialiasing: true
    implicitHeight: procCol.implicitHeight + Theme.gap * 2

    Column {
      id: procCol

      anchors.fill: parent
      anchors.margins: Theme.gap
      spacing: Math.round(3 * Theme.scale)

      BatteryProcRow {
        header: true
        procCols: root.procCols
        procSort: root.procSort
        procAsc: root.procAsc
        procFiltered: root.procFiltered
        onSortRequested: key => root.sortKeyChosen(key)
        onGroupToggleRequested: key => root.groupToggleChosen(key)
      }

      Rectangle {
        width: parent.width
        height: 1
        color: Theme.surfaceHigher
        opacity: 0.5
      }

      Column {
        id: procStripes

        readonly property real rowH: Math.round(22 * Theme.scale)
        readonly property real rowGap: Math.round(3 * Theme.scale)
        readonly property real avail: root.maxCardHeight
          - (root.contentPad + root.contentOuterPad + root.contentInset
            + Theme.gap * 4 + rowGap * 2 + Math.round(18 * Theme.scale) + 1
            + root.powerHeaderHeight + root.statGridHeight + procFilterBox.height)
        readonly property int uncappedRows: Math.max(0,
          Math.floor((avail + rowGap) / (rowH + rowGap)))
        readonly property int rowCount: Math.max(1, Math.min(root.procMax, uncappedRows))
        readonly property real rowFill: rowCount * rowH + (rowCount - 1) * rowGap

        width: parent.width
        height: uncappedRows <= root.procMax ? Math.max(avail, rowFill) : rowFill
        spacing: rowGap
        visible: root.procRaw.length === 0

        Repeater {
          model: procStripes.rowCount

          delegate: BatteryProcStripeRow {
            contentPad: root.contentPad
          }
        }
      }

      Item {
        id: procBody

        readonly property real emptyHeight: Math.round(76 * Theme.scale) + Theme.gap
        readonly property bool empty: root.procRaw.length !== 0
          && root.procTarget.length === 0
        readonly property real targetHeight: empty
          ? emptyHeight
          : root.procFill !== null
            ? root.procFill.length * (procStripes.rowH + procList.spacing)
              - procList.spacing
            : procList.contentHeight
        property real bodyHeight: 0

        width: parent.width
        height: bodyHeight

        onTargetHeightChanged: root.bodyTargetChanged()

        NumberAnimation {
          id: bodyAnim

          target: procBody
          property: "bodyHeight"
          duration: 220
          easing.type: Easing.OutCubic
        }

        ListView {
          id: procList

          width: parent.width
          height: contentHeight
          interactive: false
          spacing: Math.round(3 * Theme.scale)
          visible: root.procRaw.length !== 0
          model: root.listModel

          delegate: Item {
            id: rowWrap

            required property int index
            required property string kind
            required property int key
            required property string name
            required property string icon
            required property string letter
            required property color accent
            required property int count
            required property bool expanded
            required property real cpu
            required property real mem
            required property real disk
            required property real net
            required property real dgpu
            required property real dvram
            required property real igpu
            required property real ivram

            readonly property var rowData: ({
                kind: kind,
                key: key,
                name: name,
                icon: icon,
                letter: letter,
                accent: accent,
                count: count,
                expanded: expanded,
                cpu: cpu,
                mem: mem,
                disk: disk,
                net: net,
                dgpu: dgpu,
                dvram: dvram,
                igpu: igpu,
                ivram: ivram
              })

            width: procList.width
            height: Math.round(22 * Theme.scale)

            Rectangle {
              anchors.fill: parent
              anchors.leftMargin: -(Theme.gap + root.contentPad)
              anchors.rightMargin: -(Theme.gap + root.contentPad)
              color: Theme.surfaceHigh
              opacity: rowHover.hovered ? 0.55 : rowWrap.index % 2 === 1 ? 0.16 : 0
              Behavior on opacity {
                NumberAnimation {
                  duration: 120
                }
              }
            }

            MouseArea {
              anchors.fill: parent
              acceptedButtons: Qt.RightButton
              cursorShape: Qt.ArrowCursor
              onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                  const p = rowWrap.mapToItem(null, mouse.x, mouse.y)
                  root.menuRequested(rowWrap.rowData, p.x, p.y)
                }
              }
            }

            BatteryProcRow {
              width: parent.width
              height: parent.height
              item: rowWrap.rowData
              procCols: root.procCols
              procSort: root.procSort
              procAsc: root.procAsc
              procFiltered: root.procFiltered
              onSortRequested: key => root.sortKeyChosen(key)
              onGroupToggleRequested: key => root.groupToggleChosen(key)
            }

            HoverHandler {
              id: rowHover
            }
          }

          add: Transition {
            NumberAnimation {
              property: "opacity"
              from: 0
              to: 1
              duration: 150
              easing.type: Easing.OutCubic
            }
          }

          addDisplaced: Transition {
            NumberAnimation {
              property: "y"
              duration: 150
              easing.type: Easing.OutCubic
            }
          }

          remove: Transition {
            NumberAnimation {
              property: "opacity"
              to: 0
              duration: 150
              easing.type: Easing.OutCubic
            }
          }

          removeDisplaced: Transition {
            NumberAnimation {
              property: "y"
              duration: 150
              easing.type: Easing.OutCubic
            }
          }

          move: Transition {
            NumberAnimation {
              property: "y"
              duration: 150
              easing.type: Easing.OutCubic
            }
          }

          moveDisplaced: Transition {
            NumberAnimation {
              property: "y"
              duration: 150
              easing.type: Easing.OutCubic
            }
          }
        }

        PlaceholderCard {
          shown: procBody.empty
          bodyHeight: procBody.height
          animateHeight: false
          icon: "search"
          text: "No matching processes"
        }
      }
    }

    InnerFillet {
      x: procCard.width - procFilterBox.width - width
      y: -height
      radius: procFilterBox.radius
      color: procFilterBox.color
    }
  }
}
