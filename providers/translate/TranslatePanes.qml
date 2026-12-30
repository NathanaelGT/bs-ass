import QtQuick
import "../../theme"
import "../../components"

Row {
  id: root

  property var launcher: null
  property int paneHeight: 0
  property int panePad: 0
  property int toolbarHeight: 0
  property string trimmedInput: ""
  property bool hasOutput: false
  property string outputText: ""
  property bool loading: false
  property string errorText: ""
  property bool showError: false
  property bool copiedFeedback: false
  property bool syncingInput: false
  property var shortcutHandler: function (key, modifiers) {
    return false
  }
  property var copyShortcutHandler: function (key, modifiers, hasSelection) {
    return false
  }
  property var cursorHandler: function (flick, rect) {}

  readonly property string text: inputEdit.text
  readonly property bool inputActiveFocus: inputEdit.activeFocus
  readonly property real paneWidth: Math.max(1, (width - Theme.gap) / 2)

  signal debounceRestart()
  signal debounceStop()
  signal copyAndCloseRequested()
  signal translateRequested()
  signal goBackRequested()
  signal clearRequested()
  signal copyRequested()

  function setText(next) {
    inputEdit.text = next
    inputEdit.cursorPosition = next.length
  }

  function focusInput() {
    inputEdit.forceActiveFocus()
  }

  width: parent.width
  spacing: Theme.gap

  Rectangle {
    id: inputPane

    width: root.paneWidth
    height: root.paneHeight
    radius: Theme.rowRadius
    color: Theme.surface
    border.width: inputEdit.activeFocus ? 1 : 0
    border.color: Theme.primary
    antialiasing: true
    clip: true

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.IBeamCursor
      onClicked: root.focusInput()
    }

    Flickable {
      id: inputFlick

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.bottom: inputFooter.top
      anchors.leftMargin: root.panePad
      anchors.rightMargin: root.panePad
      anchors.topMargin: root.panePad
      anchors.bottomMargin: Math.round(4 * Theme.scale)
      contentWidth: width
      contentHeight: Math.max(height, inputEdit.contentHeight)
      boundsBehavior: Flickable.StopAtBounds
      interactive: contentHeight > height
      clip: true

      Text {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        visible: inputEdit.text.length === 0
        text: "Enter text"
        color: Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge
        wrapMode: Text.Wrap
      }

      TextEdit {
        id: inputEdit

        width: inputFlick.width
        height: Math.max(inputFlick.height, contentHeight)
        color: Theme.text
        selectionColor: Theme.primary
        selectedTextColor: Theme.onAccent
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge
        wrapMode: TextEdit.Wrap
        selectByMouse: true
        focus: true

        onCursorRectangleChanged: root.cursorHandler(inputFlick, cursorRectangle)
        onActiveFocusChanged: {
          if (activeFocus && root.launcher && !root.launcher.focusLock) {
            root.launcher.commitParam()
            root.launcher.focusTarget = "term"
            root.launcher.dropdownOpen = false
          }
        }
        onTextChanged: {
          if (root.syncingInput || !root.launcher) {
            return
          }
          root.launcher.setProviderTerm(text)
          if (text.trim().length > 0) {
            root.debounceRestart()
          } else {
            root.debounceStop()
          }
        }

        Keys.onPressed: event => {
          if (!root.launcher) {
            return
          }
          if (root.shortcutHandler(event.key, event.modifiers)
            || root.copyShortcutHandler(
              event.key,
              event.modifiers,
              inputEdit.selectedText.length > 0
            )) {
            event.accepted = true
            return
          }
          if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            && !(event.modifiers & Qt.ShiftModifier)) {
            if (root.hasOutput) {
              root.copyAndCloseRequested()
            } else {
              root.translateRequested()
            }
            event.accepted = true
          } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            root.launcher.onParamMoveFocus(event.modifiers & Qt.ShiftModifier ? -1 : 1)
            event.accepted = true
          } else if (event.key === Qt.Key_Backspace && inputEdit.length === 0
            && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier
              | Qt.ShiftModifier | Qt.MetaModifier))) {
            root.goBackRequested()
            event.accepted = true
          } else if (event.key === Qt.Key_Escape) {
            if (root.launcher.dropdownOpen) {
              root.launcher.focusTerm()
            } else {
              root.goBackRequested()
            }
            event.accepted = true
          } else if (event.key >= Qt.Key_F1 && event.key <= Qt.Key_F8) {
            root.launcher.jumpToParam(event.key - Qt.Key_F1 + 1)
            event.accepted = true
          }
        }
      }
    }

    Item {
      id: inputFooter

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.leftMargin: root.panePad
      anchors.rightMargin: Math.round(6 * Theme.scale)
      anchors.bottomMargin: Math.round(6 * Theme.scale)
      height: root.toolbarHeight

      Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        visible: inputEdit.text.length > 0
        text: inputEdit.text.length + " chars"
        color: Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
      }

      IconButton {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: inputEdit.text.length > 0
        size: root.toolbarHeight
        glyphSize: Theme.iconSize
        name: "x"
        iconColor: hovered ? Theme.text : Theme.subtext
        onClicked: root.clearRequested()
      }
    }
  }

  Rectangle {
    id: outputPane

    width: root.paneWidth
    height: root.paneHeight
    radius: Theme.rowRadius
    color: Theme.surface
    antialiasing: true
    clip: true

    Flickable {
      id: outputFlick

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.bottom: outputFooter.top
      anchors.leftMargin: root.panePad
      anchors.rightMargin: root.panePad
      anchors.topMargin: root.panePad
      anchors.bottomMargin: Math.round(4 * Theme.scale)
      contentWidth: width
      contentHeight: Math.max(height, outputEdit.contentHeight)
      boundsBehavior: Flickable.StopAtBounds
      interactive: contentHeight > height
      clip: true

      Text {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        visible: root.trimmedInput.length === 0
        text: "Translation"
        color: Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge
        wrapMode: Text.Wrap
      }

      Row {
        anchors.left: parent.left
        anchors.top: parent.top
        spacing: Theme.gap
        visible: root.trimmedInput.length > 0 && root.loading
          && root.outputText.length === 0

        Spinner {
          anchors.verticalCenter: parent.verticalCenter
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "Translating..."
          color: Theme.subtext
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeLarge
        }
      }

      Text {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        visible: root.showError
        text: root.errorText
        color: Theme.red
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        wrapMode: Text.Wrap
      }

      TextEdit {
        id: outputEdit

        width: outputFlick.width
        height: Math.max(outputFlick.height, contentHeight)
        visible: root.hasOutput
        text: root.outputText
        readOnly: true
        selectByMouse: true
        wrapMode: TextEdit.Wrap
        color: Theme.text
        selectionColor: Theme.primary
        selectedTextColor: Theme.onAccent
        opacity: root.loading ? 0.5 : 1
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge

        Keys.onPressed: event => {
          if (root.copyShortcutHandler(
            event.key,
            event.modifiers,
            outputEdit.selectedText.length > 0
          )) {
            event.accepted = true
          }
        }
      }
    }

    Item {
      id: outputFooter

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.leftMargin: root.panePad
      anchors.rightMargin: Math.round(6 * Theme.scale)
      anchors.bottomMargin: Math.round(6 * Theme.scale)
      height: root.toolbarHeight

      Spinner {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        visible: root.trimmedInput.length > 0 && root.loading
          && root.outputText.length > 0
        running: visible
      }

      IconButton {
        id: retryBtn

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: root.showError
        size: root.toolbarHeight
        glyphSize: Theme.iconSize
        name: "refresh"
        iconColor: hovered ? Theme.text : Theme.subtext
        onClicked: root.translateRequested()
      }

      IconButton {
        id: copyBtn

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: root.hasOutput
        size: root.toolbarHeight
        glyphSize: Theme.iconSize
        name: root.copiedFeedback ? "check" : "copy"
        iconColor: root.copiedFeedback
          ? Theme.green
          : (hovered ? Theme.text : Theme.subtext)
        onClicked: root.copyRequested()
      }
    }
  }
}
