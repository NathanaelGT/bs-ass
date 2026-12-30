import QtQuick
import "../../theme"
import "../../components"
import "../../services"

Column {
  id: root

  property var launcher: null
  property alias input: searchInput
  property alias iconSlot: searchIconSlot
  readonly property real rowHeight: searchRow.height

  width: parent.width
  spacing: Theme.gap

  Item {
    id: searchRow

    width: parent.width
    height: Math.max(launcher.iconSlotSize, searchInput.implicitHeight,
      providerBadge.height, paramChips.height)

    Item {
      id: searchIconSlot

      anchors.left: parent.left
      anchors.leftMargin: launcher.iconInset
      anchors.verticalCenter: parent.verticalCenter
      visible: !launcher.pillActive
      width: launcher.pillActive ? 0 : launcher.iconSlotSize
      height: width

      Icon {
        anchors.centerIn: parent
        name: launcher.atMode ? "at" : "search"
        font.pixelSize: Theme.iconSizeLarge
      }
    }

    Item {
      id: providerBadge

      anchors.left: searchIconSlot.right
      anchors.leftMargin: launcher.pillActive ? 0 : launcher.textGap
      anchors.verticalCenter: parent.verticalCenter
      visible: launcher.pillActive && !launcher.viewOwnsInput
      width: visible ? launcher.iconSlotSize : 0
      height: visible ? launcher.iconSlotSize : 0

      Image {
        id: badgeLogo

        anchors.fill: parent
        source: launcher.currentProvider ? launcher.currentProvider.logo : ""
        sourceSize: Qt.size(width, height)
        fillMode: Image.PreserveAspectFit
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: launcher.clearPill()
      }
    }

    Row {
      id: customProviderBar

      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      spacing: Math.round(8 * Theme.scale)
      visible: launcher.viewOwnsInput

      Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: "chevron-left"
        color: customBackMouse.containsMouse ? Theme.text : Theme.subtext
        font.pixelSize: Theme.iconSize
      }

      Image {
        anchors.verticalCenter: parent.verticalCenter
        width: launcher.iconSlotSize
        height: launcher.iconSlotSize
        source: launcher.currentProvider ? launcher.currentProvider.logo : ""
        sourceSize: Qt.size(width, height)
        fillMode: Image.PreserveAspectFit
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: launcher.currentProvider ? launcher.currentProvider.name : ""
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Medium
      }
    }

    MouseArea {
      id: customBackMouse

      anchors.fill: customProviderBar
      anchors.margins: -Math.round(4 * Theme.scale)
      visible: launcher.viewOwnsInput
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: launcher.clearPill()
    }

    Row {
      id: paramChips

      anchors.left: providerBadge.right
      anchors.leftMargin: Math.round(8 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Theme.chipRowGap
      visible: !launcher.viewOwnsInput && launcher.providerParams().length > 0

      Repeater {
        model: launcher.viewOwnsInput ? [] : launcher.providerParams()

        delegate: ParamChip {
          id: chipItem

          required property var modelData

          param: modelData
          valueState: launcher.paramStateWithError(modelData.key)
          active: launcher.focusTarget === modelData.key
          dropdown: Providers.hasDropdown(modelData)

          onActiveChanged: if (active) {
            launcher.activeChip = chipItem
          }
          onEdited: text => launcher.onParamEdited(modelData.key, text)
          onMoveFocus: direction => launcher.onParamMoveFocus(direction)
          onDismiss: launcher.focusTerm()
          onAccept: launcher.onParamAccept()
          onCandidateStep: direction => launcher.candidateStep(direction)
          onCandidateAccept: launcher.candidateAccept()
          onFocusRequested: launcher.focusParam(modelData.key)
          onQueryRequested: launcher.focusTerm()
          onParamJump: index => launcher.jumpToParam(index)
          onReady: launcher.registerChip(modelData.key, chipItem)

          Component.onDestruction: launcher.unregisterChip(modelData.key)
        }
      }
    }

    TextInput {
      id: searchInput

      anchors.left: searchIconSlot.right
      anchors.leftMargin: launcher.pillActive
        ? providerBadge.width + Math.round(8 * Theme.scale)
          + (paramChips.width > 0 ? paramChips.width + Math.round(8 * Theme.scale) : 0)
        : launcher.textGap
      anchors.right: parent.right
      anchors.rightMargin: launcher.iconInset
      anchors.verticalCenter: parent.verticalCenter
      visible: !launcher.viewOwnsInput
      color: Theme.text
      selectionColor: Theme.primary
      selectedTextColor: Theme.onAccent
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeLarge
      focus: !launcher.viewOwnsInput && launcher.focusTarget === "term"
      clip: true
      onTextChanged: launcher.handleSearchText(text)
      onAccepted: launcher.acceptCurrent()
      onActiveFocusChanged: if (activeFocus && !launcher.focusLock) {
        launcher.commitParam()
        launcher.focusTarget = "term"
        launcher.dropdownOpen = false
      }

      Text {
        width: parent.width
        anchors.verticalCenter: parent.verticalCenter
        visible: searchInput.text.length === 0
        text: launcher.searchPlaceholder()
        color: Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge
        elide: Text.ElideRight
        maximumLineCount: 1
      }

      Keys.onUpPressed: launcher.moveSelection(-1)
      Keys.onDownPressed: launcher.moveSelection(1)
      Keys.onPressed: event => {
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
          launcher.onParamMoveFocus(event.modifiers & Qt.ShiftModifier ? -1 : 1)
          event.accepted = true
        } else if (event.key === Qt.Key_Space && event.modifiers & Qt.ControlModifier) {
          launcher.focusTerm()
          event.accepted = true
        } else if (event.key === Qt.Key_Backspace && launcher.handleAtBackspace()) {
          event.accepted = true
        } else if (event.key === Qt.Key_PageUp) {
          launcher.moveSelection(-launcher.maxVisibleRows)
          event.accepted = true
        } else if (event.key === Qt.Key_PageDown) {
          launcher.moveSelection(launcher.maxVisibleRows)
          event.accepted = true
        } else if (event.key === Qt.Key_F && (event.modifiers & Qt.ControlModifier)) {
          launcher.favoriteSelected()
          event.accepted = true
        } else if (event.key >= Qt.Key_F1
                   && event.key < Qt.Key_F1 + launcher.maxVisibleRows) {
          if (launcher.providerParams().length > 0) {
            launcher.jumpToParam(event.key - Qt.Key_F1 + 1)
            event.accepted = true
          } else if (launcher.activateVisible(event.key - Qt.Key_F1)) {
            event.accepted = true
          }
        }
      }
      Keys.onEscapePressed: Panels.close()
    }
  }

  Rectangle {
    width: parent.width
    height: 1
    color: Theme.surfaceHigh
    visible: !launcher.viewOwnsInput
  }
}
