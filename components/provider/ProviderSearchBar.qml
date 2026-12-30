import QtQuick
import "../../theme"
import ".."

Rectangle {
  id: root

  property string iconName: "search"
  property string placeholder: ""
  property bool errorBorder: false
  property bool hasError: false
  property var launcher: null
  property bool syncing: false
  property bool debouncedSearch: true
  property bool searching: false
  property var copyShortcutHandler: function (key, modifiers, hasSelection) {
    return false
  }

  readonly property string text: inputEdit.text
  readonly property bool inputActiveFocus: inputEdit.activeFocus

  property bool localSyncing: false

  signal debounceRestart()
  signal debounceStop()
  signal enterPressed()
  signal upPressed()
  signal downPressed()
  signal escapePressed()
  signal backspaceEmpty()
  signal clearRequested()

  function focusInput() {
    inputEdit.forceActiveFocus()
  }

  function setText(next) {
    inputEdit.text = next
    inputEdit.cursorPosition = next.length
  }

  radius: Theme.rowRadius
  color: Theme.surface
  border.width: inputEdit.activeFocus || root.errorBorder && root.hasError ? 1 : 0
  border.color: root.errorBorder && root.hasError ? Theme.red : Theme.primary
  antialiasing: true

  Icon {
    id: searchIcon

    anchors.left: parent.left
    anchors.leftMargin: Math.round(10 * Theme.scale)
    anchors.verticalCenter: parent.verticalCenter
    name: root.iconName
    color: root.errorBorder && root.hasError
      ? Theme.red
      : inputEdit.activeFocus ? Theme.primary : Theme.subtext
    font.pixelSize: Theme.iconSize
  }

  Text {
    anchors.left: inputEdit.left
    anchors.right: trailingRow.left
    anchors.rightMargin: Math.round(8 * Theme.scale)
    anchors.verticalCenter: parent.verticalCenter
    visible: inputEdit.text.length === 0
    text: root.placeholder
    color: Theme.overlay
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeLarge
    elide: Text.ElideRight
    maximumLineCount: 1
  }

  TextInput {
    id: inputEdit

    anchors.left: searchIcon.right
    anchors.leftMargin: Math.round(8 * Theme.scale)
    anchors.right: trailingRow.left
    anchors.rightMargin: Math.round(8 * Theme.scale)
    anchors.verticalCenter: parent.verticalCenter
    color: Theme.text
    selectionColor: Theme.primary
    selectedTextColor: Theme.onAccent
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeLarge
    clip: true
    focus: true
    selectByMouse: true

    onActiveFocusChanged: {
      if (activeFocus && root.launcher && !root.launcher.focusLock) {
        root.launcher.commitParam()
        root.launcher.focusTarget = "term"
        root.launcher.dropdownOpen = false
      }
    }

    onTextChanged: {
      if (root.syncing || root.localSyncing || !root.launcher) {
        return
      }
      let value = text
      if (/^\s/.test(value)) {
        root.localSyncing = true
        const removed = value.length - value.replace(/^\s+/, "").length
        value = value.replace(/^\s+/, "")
        inputEdit.text = value
        inputEdit.cursorPosition = Math.max(0, inputEdit.cursorPosition - removed)
        root.localSyncing = false
      }
      root.launcher.setProviderTerm(value)
      if (root.debouncedSearch) {
        if (value.trim().length > 0) {
          root.debounceRestart()
        } else {
          root.debounceStop()
        }
      }
    }

    Keys.onPressed: event => {
      if (!root.launcher) {
        return
      }
      if (root.copyShortcutHandler(
        event.key,
        event.modifiers,
        inputEdit.selectedText.length > 0
      )) {
        event.accepted = true
        return
      }
      if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
        root.enterPressed()
        event.accepted = true
      } else if (event.key === Qt.Key_Up) {
        root.upPressed()
        event.accepted = true
      } else if (event.key === Qt.Key_Down) {
        root.downPressed()
        event.accepted = true
      } else if (event.key === Qt.Key_Escape) {
        root.escapePressed()
        event.accepted = true
      } else if (event.key === Qt.Key_Backspace && inputEdit.length === 0
        && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier
          | Qt.ShiftModifier | Qt.MetaModifier))) {
        root.backspaceEmpty()
        event.accepted = true
      }
    }
  }

  Row {
    id: trailingRow

    anchors.right: parent.right
    anchors.rightMargin: Math.round(6 * Theme.scale)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Math.round(4 * Theme.scale)
    width: implicitWidth
    height: implicitHeight

    Spinner {
      anchors.verticalCenter: parent.verticalCenter
      visible: root.searching && root.debouncedSearch
      running: root.searching && root.debouncedSearch
    }

    IconButton {
      anchors.verticalCenter: parent.verticalCenter
      visible: inputEdit.text.length > 0
      size: Math.round(28 * Theme.scale)
      glyphSize: Math.round(12 * Theme.scale)
      name: "x"
      iconColor: hovered ? Theme.text : Theme.subtext
      onClicked: root.clearRequested()
    }
  }
}
