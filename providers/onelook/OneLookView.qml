import QtQuick
import Quickshell
import "../../theme"
import "../../components"
import "../../components/provider"

ProviderView {
  id: root

  readonly property var selectedSynonyms: root.selectedItem && root.selectedItem.synonyms
    ? root.selectedItem.synonyms
    : []

  searchPlaceholder: "Search OneLook for a word or phrase"
  listHeader: "Words"
  listEmptyText: "Matches appear here"
  listErrorText: "Search failed"
  listNoItemsText: "No matches"
  noResultsNoun: "matches"
  hintBody: "Type above to see definitions and related words from OneLook"
  enterCopyTarget: "word"
  shortcutCopyTarget: "definition"
  footerHint: "Enter copies word"
  footerActions: [
    {
      key: "word",
      label: "Copy word",
      glyph: "copy"
    },
    {
      key: "definition",
      label: "Copy definition",
      glyph: "copy"
    }
  ]
  extraState: function () {
    const words = []
    for (let i = 0; i < root.results.length; i++) {
      words.push(String(root.results[i].word))
    }
    return {
      words: words,
      selectedWord: root.selectedItem ? String(root.selectedItem.word) : "",
      selectedDef: root.plainDefinition(root.selectedItem),
      selectedRichDef: root.richDefinition(root.selectedItem),
      synonyms: root.selectedSynonyms.slice()
    }
  }

  function copyWord() {
    if (!root.selectedItem) {
      return
    }
    Quickshell.clipboardText = String(root.selectedItem.word)
    root.flashCopied("word")
  }

  function copyDefinition() {
    const text = root.plainDefinition(root.selectedItem)
    if (text.length === 0) {
      return
    }
    Quickshell.clipboardText = text
    root.flashCopied("definition")
  }

  function searchSynonym(word) {
    const next = String(word)
    if (next.length === 0) {
      return
    }
    root.setInputText(next)
    if (root.launcher) {
      root.launcher.setProviderTerm(next)
    }
    root.triggerSearch()
    root.focusInput()
  }

  function richDefinition(item) {
    if (!item) {
      return ""
    }
    const raw = String(item.def === undefined || item.def === null ? "" : item.def)
    return root.provider && root.provider.defRich ? root.provider.defRich(raw) : raw
  }

  function plainDefinition(item) {
    if (!item) {
      return ""
    }
    const raw = String(item.def === undefined || item.def === null ? "" : item.def)
    return root.provider && root.provider.plainDef ? root.provider.plainDef(raw) : raw
  }

  onCopyRequested: target => {
    if (target === "word") {
      root.copyWord()
    } else if (target === "definition") {
      root.copyDefinition()
    }
  }

  component SynChip: Rectangle {
    id: chip

    property string word: ""

    signal clicked

    width: label.implicitWidth + Theme.chipPadX * 2
    height: Theme.chipHeight
    radius: Theme.chipRadius
    color: chipMouse.containsMouse ? Theme.surfaceHigher : Theme.surfaceHigh
    antialiasing: true

    Text {
      id: label

      anchors.centerIn: parent
      text: chip.word
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
    }

    MouseArea {
      id: chipMouse

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: chip.clicked()
    }
  }

  Text {
    width: parent.width
    text: root.selectedItem ? String(root.selectedItem.word) : ""
    color: Theme.text
    font.family: Theme.fontFamily
    font.pixelSize: Math.round(18 * Theme.scale)
    font.weight: Font.Medium
    wrapMode: Text.Wrap
  }

  Text {
    width: parent.width
    visible: text.length > 0
    text: root.richDefinition(root.selectedItem)
    textFormat: Text.StyledText
    color: Theme.text
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeLarge
    wrapMode: Text.Wrap
  }

  Column {
    width: parent.width
    spacing: Math.round(4 * Theme.scale)
    visible: root.selectedSynonyms.length > 0

    SectionLabel {
      label: "Related words"
    }

    Flow {
      width: parent.width
      height: implicitHeight
      spacing: Theme.chipGap

      Repeater {
        model: root.selectedSynonyms

        delegate: SynChip {
          required property var modelData

          word: String(modelData)
          onClicked: root.searchSynonym(modelData)
        }
      }
    }
  }
}
