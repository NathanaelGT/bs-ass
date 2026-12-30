import QtQuick
import Quickshell
import "../../theme"
import "../../components"
import "../../components/provider"

ProviderView {
  id: root

  readonly property var selectedMeanings: root.selectedItem && root.selectedItem.meanings
    ? root.selectedItem.meanings
    : []

  searchPlaceholder: "Search KBBI for a word"
  listHeader: "Entries"
  noResultsNoun: "entries"
  hintBody: "Type above to see definitions and examples from KBBI"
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
    const entries = []
    for (let i = 0; i < root.results.length; i++) {
      entries.push(String(root.results[i].word))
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
      entryCount: root.results.length,
      entries: entries,
      selectedWord: root.selectedItem ? String(root.selectedItem.word) : "",
      meaningCount: root.selectedMeanings.length,
      definitions: definitions,
      labels: labels,
      examples: examples
    }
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
      const labels = meaning.syn && String(meaning.syn).length > 0
        ? "(" + String(meaning.syn) + ") "
        : ""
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

  onCopyRequested: target => {
    if (target === "word") {
      root.copyWord()
    } else if (target === "definition") {
      root.copyDefinition()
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
