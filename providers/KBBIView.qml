import QtQuick
import Quickshell
import "../theme"
import "../components"
import "../services"

Item {
  id: root

  property var launcher: null
  property bool attached: false
  property bool syncingInput: false
  property int selectedIndex: 0
  property string copiedTarget: ""

  readonly property int barHeight: Math.round(34 * Theme.scale)
  readonly property int paneHeight: Math.round(260 * Theme.scale)
  readonly property int panePad: Math.round(12 * Theme.scale)
  readonly property int toolbarHeight: Math.round(28 * Theme.scale)
  readonly property int wordRowHeight: Math.round(32 * Theme.scale)
  readonly property int wordGap: Math.round(3 * Theme.scale)
  readonly property int wordStride: root.wordRowHeight + root.wordGap
  readonly property int wordHeaderTop: Math.round(8 * Theme.scale)
  readonly property int wordBottomPad: Math.round(4 * Theme.scale)
  readonly property int wordVisibleRows: Math.max(1, Math.floor((root.paneHeight - root.wordHeaderTop - root.toolbarHeight - root.wordBottomPad + root.wordGap) / root.wordStride))
  readonly property int wordViewportHeight: root.wordVisibleRows * root.wordStride - root.wordGap
  readonly property int edgePad: Math.round(2 * Theme.scale)

  readonly property var session: root.launcher ? root.launcher.providerSession : ({
      loading: false,
      error: "",
      results: []
    })
  readonly property string trimmedInput: inputEdit.text.trim()
  readonly property bool loading: root.session.loading === true
  readonly property bool dirty: root.launcher ? root.launcher.providerDirty === true : false
  readonly property bool searching: root.trimmedInput.length > 0 && (root.loading || root.dirty)
  readonly property bool settled: root.trimmedInput.length > 0 && !root.loading && !root.dirty
  readonly property bool hasError: root.settled && root.session.error.length > 0
  readonly property var entries: root.settled && root.session.error.length === 0 ? (root.session.results || []) : []
  readonly property bool showResults: root.entries.length > 0
  readonly property bool noResults: root.settled && root.session.error.length === 0 && root.entries.length === 0
  readonly property var selectedItem: {
    if (!root.showResults) {
      return null
    }
    if (root.selectedIndex >= 0 && root.selectedIndex < root.entries.length) {
      return root.entries[root.selectedIndex]
    }
    return root.entries[0]
  }
  readonly property var selectedMeanings: root.selectedItem && root.selectedItem.meanings ? root.selectedItem.meanings : []
  readonly property var wordStops: {
    const out = []
    for (let i = 0; i < root.entries.length; i++) {
      out.push(i * root.wordStride)
    }
    return out
  }

  implicitHeight: layoutCol.implicitHeight + root.edgePad * 2

  function goBack() {
    if (root.launcher) {
      root.launcher.clearPill()
    }
  }

  function focusInput() {
    inputEdit.forceActiveFocus()
  }

  function setInputText(text) {
    const next = String(text === undefined || text === null ? "" : text)
    if (inputEdit.text === next) {
      return
    }
    root.syncingInput = true
    inputEdit.text = next
    inputEdit.cursorPosition = next.length
    root.syncingInput = false
  }

  function clearInput() {
    searchDebounce.stop()
    root.setInputText("")
    if (root.launcher) {
      root.launcher.setProviderTerm("")
    }
    root.focusInput()
  }

  function triggerSearch() {
    searchDebounce.stop()
    if (!root.launcher || root.trimmedInput.length === 0 || root.loading) {
      return
    }
    root.launcher.search()
  }

  function retrySearch() {
    searchDebounce.stop()
    if (!root.launcher || root.trimmedInput.length === 0 || root.loading) {
      return
    }
    root.launcher.search()
  }

  function retryIfDirty() {
    if (!root.attached || !root.launcher || root.trimmedInput.length === 0) {
      return
    }
    if (root.launcher.providerSession.loading || !root.launcher.providerDirty) {
      return
    }
    Qt.callLater(function () {
      if (!root.launcher || root.launcher.providerSession.loading || !root.launcher.providerDirty || root.trimmedInput.length === 0) {
        return
      }
      root.triggerSearch()
    })
  }

  function handleEnter() {
    searchDebounce.stop()
    if (!root.launcher) {
      return
    }
    if (root.showResults && root.selectedItem) {
      root.copyWord()
      Panels.close()
      return
    }
    if (root.trimmedInput.length > 0 && !root.loading) {
      root.launcher.search()
    }
  }

  function handleCopyShortcut(key, modifiers, hasSelection) {
    if (key === Qt.Key_C && (modifiers & Qt.ControlModifier) && !(modifiers & (Qt.ShiftModifier | Qt.AltModifier | Qt.MetaModifier)) && !hasSelection && root.selectedItem) {
      root.copyDefinition()
      return true
    }
    return false
  }

  function selectRelative(delta) {
    if (!root.showResults) {
      return
    }
    const next = Math.max(0, Math.min(root.entries.length - 1, root.selectedIndex + delta))
    if (next === root.selectedIndex) {
      return
    }
    root.setSelected(next)
  }

  function setSelected(index) {
    if (!root.showResults || index < 0 || index >= root.entries.length) {
      return
    }
    root.selectedIndex = index
    root.resetDetailScroll()
    root.ensureWordVisible(index)
  }

  function resetDetailScroll() {
    detailScroll.snap()
    detailFlick.contentY = 0
  }

  function ensureWordVisible(index) {
    if (index < 0 || index >= root.entries.length) {
      return
    }
    const rowTop = index * root.wordStride
    const maxY = Math.max(0, wordFlick.contentHeight - wordFlick.height)
    let target = wordFlick.contentY
    if (rowTop < target) {
      target = rowTop
    } else if (rowTop + root.wordRowHeight > target + wordFlick.height) {
      target = rowTop + root.wordRowHeight - wordFlick.height
    }
    wordScroll.snap()
    wordFlick.contentY = Math.max(0, Math.min(maxY, target))
  }

  function copyWord() {
    if (!root.selectedItem) {
      return
    }
    Quickshell.clipboardText = String(root.selectedItem.word)
    root.flashCopied("word")
  }

  function definitionText(item) {
    if (!item) {
      return ""
    }
    const lines = []
    const meanings = item.meanings || []
    for (let i = 0; i < meanings.length; i++) {
      const meaning = meanings[i]
      const labels = meaning.syn && String(meaning.syn).length > 0 ? "(" + String(meaning.syn) + ") " : ""
      lines.push((i + 1) + ". " + labels + String(meaning.def))
    }
    return lines.join("\n")
  }

  function copyDefinition() {
    const text = root.definitionText(root.selectedItem)
    if (text.length === 0) {
      return
    }
    Quickshell.clipboardText = text
    root.flashCopied("definition")
  }

  function flashCopied(target) {
    root.copiedTarget = target
    copyFeedbackTimer.restart()
  }

  function labelsOfMeaning(meaning) {
    if (!meaning) {
      return []
    }
    if (meaning.labels && meaning.labels.length > 0) {
      return meaning.labels
    }
    if (meaning.syn && String(meaning.syn).length > 0) {
      return String(meaning.syn).split(/,\s*/)
    }
    return []
  }

  function examplesOfMeaning(meaning) {
    if (!meaning) {
      return []
    }
    if (meaning.examples && meaning.examples.length > 0) {
      return meaning.examples
    }
    if (meaning.example && String(meaning.example).length > 0) {
      return [String(meaning.example)]
    }
    return []
  }

  function leftPlaceholder() {
    if (root.trimmedInput.length === 0) {
      return "Entries appear here"
    }
    if (root.searching) {
      return "Searching..."
    }
    if (root.hasError) {
      return "Lookup failed"
    }
    return "No entries"
  }

  function statusName() {
    if (root.trimmedInput.length === 0) {
      return "hint"
    }
    if (root.searching) {
      return "searching"
    }
    if (root.hasError) {
      return "error"
    }
    if (root.noResults) {
      return "no-results"
    }
    return "results"
  }

  function attachLauncher() {
    if (!root.launcher || root.attached) {
      return
    }
    root.attached = true
    Qt.callLater(function () {
      if (!root.launcher) {
        return
      }
      root.setInputText(root.launcher.providerTerm)
      root.focusInput()
      if (root.trimmedInput.length > 0) {
        root.triggerSearch()
      }
    })
  }

  function testViewState() {
    const words = []
    for (let i = 0; i < root.entries.length; i++) {
      words.push(String(root.entries[i].word))
    }
    const definitions = []
    const labels = []
    const examples = []
    for (let i = 0; i < root.selectedMeanings.length; i++) {
      const meaning = root.selectedMeanings[i]
      definitions.push(String(meaning.def))
      labels.push(root.labelsOfMeaning(meaning).join(", "))
      examples.push(root.examplesOfMeaning(meaning).join("; "))
    }
    return {
      status: root.statusName(),
      inputText: inputEdit.text,
      term: root.trimmedInput,
      inputFocused: inputEdit.activeFocus,
      loading: root.loading,
      dirty: root.dirty,
      searching: root.searching,
      error: root.session.error || "",
      entryCount: root.entries.length,
      entries: words,
      selectedIndex: root.selectedIndex,
      selectedWord: root.selectedItem ? String(root.selectedItem.word) : "",
      meaningCount: root.selectedMeanings.length,
      definitions: definitions,
      labels: labels,
      examples: examples,
      copied: root.copiedTarget,
      wordScrollY: wordFlick ? wordFlick.contentY : 0,
      detailScrollY: detailFlick ? detailFlick.contentY : 0
    }
  }

  onLauncherChanged: {
    if (root.launcher) {
      root.attachLauncher()
    }
  }

  onEntriesChanged: {
    wordScroll.snap()
    wordFlick.contentY = 0
    detailScroll.snap()
    detailFlick.contentY = 0
    if (root.entries.length > 0) {
      root.selectedIndex = 0
      Qt.callLater(function () {
        root.ensureWordVisible(root.selectedIndex)
      })
    } else {
      root.selectedIndex = -1
    }
  }

  Component.onDestruction: {
    searchDebounce.stop()
    copyFeedbackTimer.stop()
  }

  Connections {
    target: root.launcher

    function onQueryChanged() {
      if (!root.launcher || root.launcher.syncingTerm || !root.launcher.providerMode) {
        return
      }
      const next = root.launcher.providerTerm
      if (inputEdit.text.trim() !== next) {
        root.setInputText(next)
        if (next.length > 0) {
          searchDebounce.restart()
        } else {
          searchDebounce.stop()
        }
      }
    }

    function onProviderSessionChanged() {
      root.retryIfDirty()
    }
  }

  Timer {
    id: searchDebounce

    interval: 320
    repeat: false
    onTriggered: root.triggerSearch()
  }

  Timer {
    id: copyFeedbackTimer

    interval: 1500
    repeat: false
    onTriggered: root.copiedTarget = ""
  }

  component ActionButton: Rectangle {
    id: button

    property string label: ""
    property string glyph: "copy"
    property bool highlight: false

    signal clicked

    width: contentRow.implicitWidth + Theme.chipPadX * 2
    height: Theme.chipHeight
    radius: Theme.chipRadius
    color: buttonMouse.containsMouse ? Theme.surfaceHigher : Theme.surfaceHigh
    antialiasing: true

    Row {
      id: contentRow

      anchors.centerIn: parent
      spacing: Math.round(4 * Theme.scale)

      Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: button.highlight ? "check" : button.glyph
        color: button.highlight ? Theme.green : Theme.text
        font.pixelSize: Math.round(11 * Theme.scale)
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: button.label
        color: button.highlight ? Theme.green : Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
      }
    }

    MouseArea {
      id: buttonMouse

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: button.clicked()
    }
  }

  component LabelChip: Rectangle {
    id: chip

    property string label: ""

    width: chipText.implicitWidth + Theme.chipPadX * 2
    height: Theme.chipHeight
    radius: Theme.chipRadius
    color: Theme.surfaceHigh
    antialiasing: true

    Text {
      id: chipText

      anchors.centerIn: parent
      text: chip.label
      color: Theme.subtext
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
    }
  }

  Column {
    id: layoutCol

    x: root.edgePad
    y: root.edgePad
    width: parent.width - root.edgePad * 2
    spacing: Theme.gap

    Rectangle {
      id: searchBar

      width: parent.width
      height: root.barHeight
      radius: Theme.rowRadius
      color: Theme.surface
      border.width: inputEdit.activeFocus ? 1 : 0
      border.color: Theme.primary
      antialiasing: true

      Icon {
        id: searchIcon

        anchors.left: parent.left
        anchors.leftMargin: Math.round(10 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        name: "search"
        color: inputEdit.activeFocus ? Theme.primary : Theme.subtext
        font.pixelSize: Theme.iconSize
      }

      Text {
        anchors.left: inputEdit.left
        anchors.right: trailingRow.left
        anchors.rightMargin: Math.round(8 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        visible: inputEdit.text.length === 0
        text: "Search KBBI for a word"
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
          if (root.syncingInput || !root.launcher) {
            return
          }
          let value = text
          if (/^\s/.test(value)) {
            root.syncingInput = true
            const removed = value.length - value.replace(/^\s+/, "").length
            value = value.replace(/^\s+/, "")
            inputEdit.text = value
            inputEdit.cursorPosition = Math.max(0, inputEdit.cursorPosition - removed)
            root.syncingInput = false
          }
          root.launcher.setProviderTerm(value)
          if (value.trim().length > 0) {
            searchDebounce.restart()
          } else {
            searchDebounce.stop()
          }
        }

        Keys.onPressed: event => {
          if (!root.launcher) {
            return
          }
          if (root.handleCopyShortcut(event.key, event.modifiers, inputEdit.selectedText.length > 0)) {
            event.accepted = true
            return
          }
          if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.handleEnter()
            event.accepted = true
          } else if (event.key === Qt.Key_Up) {
            root.selectRelative(-1)
            event.accepted = true
          } else if (event.key === Qt.Key_Down) {
            root.selectRelative(1)
            event.accepted = true
          } else if (event.key === Qt.Key_Escape) {
            root.goBack()
            event.accepted = true
          } else if (event.key === Qt.Key_Backspace && inputEdit.length === 0 && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.ShiftModifier | Qt.MetaModifier))) {
            root.goBack()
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
          visible: root.searching
          running: root.searching
        }

        IconButton {
          anchors.verticalCenter: parent.verticalCenter
          visible: inputEdit.text.length > 0
          size: Math.round(28 * Theme.scale)
          glyphSize: Math.round(12 * Theme.scale)
          name: "x"
          iconColor: hovered ? Theme.text : Theme.subtext
          onClicked: root.clearInput()
        }
      }
    }

    Row {
      id: panesRow

      width: parent.width
      spacing: Theme.gap

      Rectangle {
        id: leftPane

        width: Math.round((panesRow.width - Theme.gap) * 0.36)
        height: root.paneHeight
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
          anchors.topMargin: root.wordHeaderTop
          height: root.toolbarHeight

          SectionLabel {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            label: "Entries"
          }

          Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showResults
            text: root.entries.length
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
          visible: root.showResults
          acceptedButtons: Qt.NoButton
          onWheel: event => {
            wordScroll.wheel(event)
            event.accepted = true
          }
        }

        Flickable {
          id: wordFlick

          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: leftHeader.bottom
          anchors.leftMargin: root.panePad
          anchors.rightMargin: root.panePad
          height: root.wordViewportHeight
          visible: root.showResults
          contentWidth: width
          contentHeight: Math.max(height, wordCol.implicitHeight)
          boundsBehavior: Flickable.StopAtBounds
          interactive: false
          clip: true

          Column {
            id: wordCol

            width: wordFlick.width
            spacing: root.wordGap

            Repeater {
              model: root.showResults ? root.entries : []

              delegate: Rectangle {
                id: wordRow

                required property var modelData
                required property int index

                readonly property bool selected: root.selectedIndex === wordRow.index

                width: wordCol.width
                height: root.wordRowHeight
                radius: Theme.chipRadius
                color: wordRow.selected || wordMouse.containsMouse ? Theme.surfaceHigh : "transparent"
                antialiasing: true

                Text {
                  anchors.left: parent.left
                  anchors.leftMargin: Theme.chipPadX
                  anchors.right: chevron.left
                  anchors.rightMargin: Math.round(4 * Theme.scale)
                  anchors.verticalCenter: parent.verticalCenter
                  text: String(wordRow.modelData.word)
                  color: wordRow.selected ? Theme.primary : Theme.text
                  font.family: Theme.fontFamily
                  font.pixelSize: Theme.fontSize
                  font.weight: wordRow.selected ? Font.Medium : Font.Normal
                  elide: Text.ElideRight
                  maximumLineCount: 1
                }

                Icon {
                  id: chevron

                  anchors.right: parent.right
                  anchors.rightMargin: Theme.chipPadX
                  anchors.verticalCenter: parent.verticalCenter
                  visible: wordRow.selected
                  name: "chevron-right"
                  color: Theme.primary
                  font.pixelSize: Math.round(11 * Theme.scale)
                }

                MouseArea {
                  id: wordMouse

                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: {
                    root.setSelected(wordRow.index)
                    root.focusInput()
                  }
                  onDoubleClicked: {
                    root.setSelected(wordRow.index)
                    root.copyWord()
                    root.focusInput()
                    Panels.close()
                  }
                }
              }
            }
          }
        }

        SmoothScroll {
          id: wordScroll

          target: wordFlick
          snapStops: root.wordStops
          snapRows: 2
          anchors.fill: wordFlick
        }

        ScrollGutter {
          track: wordScroll
          x: leftPane.width - Theme.scrollThumbStrip
          y: wordFlick.y
          height: wordFlick.height
        }

        Text {
          anchors.centerIn: parent
          width: parent.width - root.panePad * 2
          visible: !root.showResults
          horizontalAlignment: Text.AlignHCenter
          wrapMode: Text.Wrap
          text: root.leftPlaceholder()
          color: Theme.overlay
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
        }
      }

      Rectangle {
        id: rightPane

        width: panesRow.width - leftPane.width - Theme.gap
        height: root.paneHeight
        radius: Theme.rowRadius
        color: Theme.surface
        antialiasing: true
        clip: true

        MouseArea {
          anchors.fill: parent
          visible: root.showResults
          acceptedButtons: Qt.NoButton
          onWheel: event => {
            detailScroll.wheel(event)
            event.accepted = true
          }
        }

        Flickable {
          id: detailFlick

          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.bottom: detailFooter.top
          anchors.leftMargin: root.panePad
          anchors.rightMargin: root.panePad
          anchors.topMargin: root.panePad
          anchors.bottomMargin: Math.round(4 * Theme.scale)
          visible: root.showResults
          contentWidth: width
          contentHeight: Math.max(height, detailCol.implicitHeight)
          boundsBehavior: Flickable.StopAtBounds
          interactive: false
          clip: true

          Column {
            id: detailCol

            width: detailFlick.width
            spacing: Theme.gap

            Text {
              width: parent.width
              text: root.selectedItem ? String(root.selectedItem.word) : ""
              color: Theme.text
              font.family: Theme.fontFamily
              font.pixelSize: Math.round(18 * Theme.scale)
              font.weight: Font.Medium
              wrapMode: Text.Wrap
            }

            Column {
              id: meaningsCol

              width: parent.width
              spacing: Math.round(10 * Theme.scale)

              Repeater {
                model: root.selectedMeanings

                delegate: Column {
                  id: meaningCol

                  required property var modelData
                  required property int index

                  width: meaningsCol.width
                  spacing: Math.round(4 * Theme.scale)

                  Flow {
                    width: parent.width
                    height: implicitHeight
                    spacing: Theme.chipGap
                    visible: root.labelsOfMeaning(meaningCol.modelData).length > 0

                    Repeater {
                      model: root.labelsOfMeaning(meaningCol.modelData)

                      delegate: LabelChip {
                        required property var modelData

                        label: String(modelData)
                      }
                    }
                  }

                  Text {
                    width: parent.width
                    text: (meaningCol.index + 1) + ". " + String(meaningCol.modelData.def)
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLarge
                    wrapMode: Text.Wrap
                  }

                  Repeater {
                    model: root.examplesOfMeaning(meaningCol.modelData)

                    delegate: Text {
                      required property var modelData

                      width: meaningCol.width - Math.round(8 * Theme.scale)
                      x: Math.round(8 * Theme.scale)
                      text: "— " + String(modelData)
                      color: Theme.subtext
                      font.family: Theme.fontFamily
                      font.pixelSize: Theme.fontSize
                      font.italic: true
                      wrapMode: Text.Wrap
                    }
                  }
                }
              }
            }
          }
        }

        SmoothScroll {
          id: detailScroll

          target: detailFlick
          anchors.fill: detailFlick
        }

        ScrollGutter {
          track: detailScroll
          x: rightPane.width - Theme.scrollThumbStrip
          y: detailFlick.y
          height: detailFlick.height
        }

        Item {
          id: detailFooter

          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.leftMargin: root.panePad
          anchors.rightMargin: root.panePad
          anchors.bottomMargin: Math.round(6 * Theme.scale)
          height: root.toolbarHeight
          visible: root.showResults

          Text {
            anchors.left: parent.left
            anchors.right: footerButtons.left
            anchors.rightMargin: Theme.gap
            anchors.verticalCenter: parent.verticalCenter
            text: "Enter copies word"
            color: Theme.overlay
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            elide: Text.ElideRight
            maximumLineCount: 1
          }

          Row {
            id: footerButtons

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(4 * Theme.scale)
            width: implicitWidth
            height: implicitHeight

            ActionButton {
              label: "Copy word"
              glyph: "copy"
              highlight: root.copiedTarget === "word"
              onClicked: {
                root.copyWord()
                root.focusInput()
              }
            }

            ActionButton {
              label: "Copy definition"
              glyph: "copy"
              highlight: root.copiedTarget === "definition"
              onClicked: {
                root.copyDefinition()
                root.focusInput()
              }
            }
          }
        }

        Item {
          anchors.centerIn: parent
          width: parent.width - root.panePad * 2
          height: loadingCol.implicitHeight
          visible: root.searching

          Column {
            id: loadingCol

            width: parent.width
            spacing: Theme.gap

            Item {
              width: parent.width
              height: loadingSpinner.implicitHeight

              Spinner {
                id: loadingSpinner

                anchors.centerIn: parent
                running: root.searching
              }
            }

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              text: "Looking up \"" + root.trimmedInput + "\""
              color: Theme.subtext
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSize
            }
          }
        }

        Item {
          anchors.centerIn: parent
          width: parent.width - root.panePad * 2
          height: errorCol.implicitHeight
          visible: root.hasError

          Column {
            id: errorCol

            width: parent.width
            spacing: Theme.gap

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              text: root.session.error
              color: Theme.red
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSizeLarge
            }

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              text: "Press Enter to retry"
              color: Theme.overlay
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSizeSmall
            }

            Item {
              width: parent.width
              height: retryButton.height

              ActionButton {
                id: retryButton

                anchors.centerIn: parent
                label: "Retry"
                glyph: "refresh"
                onClicked: {
                  root.retrySearch()
                  root.focusInput()
                }
              }
            }
          }
        }

        Item {
          anchors.centerIn: parent
          width: parent.width - root.panePad * 2
          height: noResultsCol.implicitHeight
          visible: root.noResults

          Column {
            id: noResultsCol

            width: parent.width
            spacing: Theme.gap

            Item {
              width: parent.width
              height: noResultsIcon.implicitHeight

              Icon {
                id: noResultsIcon

                anchors.centerIn: parent
                name: "search"
                color: Theme.overlay
                font.pixelSize: Math.round(24 * Theme.scale)
              }
            }

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              text: "No entries for \"" + root.trimmedInput + "\""
              color: Theme.text
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSizeLarge
            }

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              text: "Press Enter to search again"
              color: Theme.overlay
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSizeSmall
            }
          }
        }

        Item {
          anchors.centerIn: parent
          width: parent.width - root.panePad * 2
          height: hintCol.implicitHeight
          visible: root.trimmedInput.length === 0

          Column {
            id: hintCol

            width: parent.width
            spacing: Theme.gap

            Item {
              width: parent.width
              height: hintIcon.implicitHeight

              Icon {
                id: hintIcon

                anchors.centerIn: parent
                name: "search"
                color: Theme.primary
                font.pixelSize: Math.round(26 * Theme.scale)
              }
            }

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              text: "Look up a word"
              color: Theme.text
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSizeLarge
              font.weight: Font.Medium
            }

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              text: "Type above to see definitions and examples from KBBI"
              color: Theme.overlay
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSizeSmall
            }
          }
        }
      }
    }
  }
}
