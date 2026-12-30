import QtQuick
import "../../theme"
import "../../components"

Rectangle {
  id: root

  property var launcher: null
  property string paramKey: ""
  property var param: root.launcher ? root.launcher.findParam(root.paramKey) : null
  property var valueState: null
  property string displayLabel: ""
  property bool active: root.launcher ? root.launcher.focusTarget === root.paramKey : false
  property bool syncing: false
  property int selectorHeight: 0
  property int panePad: 0
  property var shortcutHandler: function (key, modifiers) {
    return false
  }
  property var copyShortcutHandler: function (key, modifiers, hasSelection) {
    return false
  }

  readonly property bool editorFocused: editor.activeFocus
  readonly property bool editorHasFocus: editor.focus
  readonly property string errorText: root.valueState && root.valueState.error
    ? root.valueState.error
    : ""
  readonly property bool hasError: root.errorText.length > 0

  function activateEditor() {
    const next = root.valueState && root.valueState.text
      ? String(root.valueState.text)
      : ""
    if (editor.text !== next) {
      root.syncing = true
      editor.text = next
      root.syncing = false
    }
    editor.selectAll()
    Qt.callLater(function () {
      editor.forceActiveFocus()
      editor.selectAll()
    })
  }

  function typeText(text) {
    editor.text = String(text)
  }

  function handleKey(key, modifiers) {
    if (!root.launcher) {
      return false
    }
    if (root.shortcutHandler(key, modifiers)) {
      return true
    }
    if (root.copyShortcutHandler(key, modifiers, editor.selectedText.length > 0)) {
      return true
    }
    if (key === Qt.Key_Tab || key === Qt.Key_Backtab) {
      root.launcher.onParamMoveFocus(modifiers & Qt.ShiftModifier ? -1 : 1)
      return true
    }
    if (key === Qt.Key_Return || key === Qt.Key_Enter) {
      root.launcher.candidateAccept()
      root.launcher.focusTerm()
      return true
    }
    if (key === Qt.Key_Escape) {
      root.launcher.focusTerm()
      return true
    }
    if (key === Qt.Key_Space && (modifiers & Qt.ControlModifier)) {
      root.launcher.focusTerm()
      return true
    }
    if (key >= Qt.Key_F1 && key <= Qt.Key_F8) {
      root.launcher.jumpToParam(key - Qt.Key_F1 + 1)
      return true
    }
    if (key === Qt.Key_Up || key === Qt.Key_Down) {
      root.launcher.candidateStep(key === Qt.Key_Up ? -1 : 1)
      return true
    }
    return false
  }

  onActiveChanged: {
    if (root.active) {
      root.activateEditor()
    }
  }

  onValueStateChanged: {
    if (root.active && root.valueState && root.valueState.text !== undefined) {
      const next = String(root.valueState.text)
      if (editor.text !== next) {
        root.syncing = true
        editor.text = next
        root.syncing = false
      }
    }
  }

  height: root.selectorHeight
  radius: Theme.rowRadius
  color: root.active || selectorMouse.containsMouse ? Theme.surfaceHigh : Theme.surface
  border.width: root.active || root.hasError ? 1 : 0
  border.color: root.hasError ? Theme.red : Theme.primary
  antialiasing: true

  Item {
    anchors.fill: parent
    anchors.leftMargin: root.panePad
    anchors.rightMargin: root.panePad

    Text {
      anchors.left: parent.left
      anchors.right: chevronIcon.left
      anchors.rightMargin: Theme.gap
      anchors.verticalCenter: parent.verticalCenter
      visible: !root.active
      text: root.displayLabel
      color: root.hasError ? Theme.red : Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSize
      font.weight: Font.Medium
      elide: Text.ElideRight
      maximumLineCount: 1
    }

    Text {
      anchors.left: parent.left
      anchors.right: chevronIcon.left
      anchors.rightMargin: Theme.gap
      anchors.verticalCenter: parent.verticalCenter
      visible: root.active && editor.text.length === 0
      text: root.displayLabel
      color: Theme.subtext
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSize
      elide: Text.ElideRight
      maximumLineCount: 1
    }

    TextInput {
      id: editor

      anchors.left: parent.left
      anchors.right: chevronIcon.left
      anchors.rightMargin: Theme.gap
      anchors.verticalCenter: parent.verticalCenter
      visible: root.active
      focus: root.active
      color: root.hasError ? Theme.red : Theme.text
      selectionColor: Theme.primary
      selectedTextColor: Theme.onAccent
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSize
      clip: true
      onTextChanged: {
        if (!root.syncing && root.launcher) {
          root.launcher.onParamEdited(root.paramKey, text)
        }
      }
      Keys.onPressed: event => {
        if (root.handleKey(event.key, event.modifiers)) {
          event.accepted = true
        }
      }
    }

    Icon {
      id: chevronIcon

      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      name: root.active ? "chevron-up" : "chevron-down"
      color: root.active ? Theme.primary : Theme.subtext
      font.pixelSize: Theme.iconSize
    }
  }

  MouseArea {
    id: selectorMouse

    anchors.fill: parent
    hoverEnabled: true
    cursorShape: root.active ? Qt.IBeamCursor : Qt.PointingHandCursor
    onClicked: {
      if (!root.launcher) {
        return
      }
      if (root.active) {
        root.launcher.focusTerm()
      } else {
        root.launcher.focusParam(root.paramKey)
      }
    }
  }
}
