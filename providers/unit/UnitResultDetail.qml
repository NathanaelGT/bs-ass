import QtQuick
import "../../theme"

Column {
  id: root

  property bool showResults: false
  property var selectedResult: null
  property var parsed: null
  property int resultValueSize: 0
  property int resultUnitSize: 0
  property var categoryTitleHandler: function (cat) {
    return ""
  }
  property var targetSymbolHandler: function (item) {
    return ""
  }
  property var targetNameHandler: function (item) {
    return ""
  }
  property var sourceTextHandler: function () {
    return ""
  }

  width: parent.width
  spacing: Math.round(8 * Theme.scale)
  visible: root.showResults

  Row {
    id: resultCategory

    spacing: Math.round(7 * Theme.scale)

    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: Math.round(9 * Theme.scale)
      height: width
      radius: width / 2
      color: root.selectedResult
        ? root.selectedResult.color || Theme.overlay
        : Theme.overlay
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: root.selectedResult && root.parsed
        ? root.categoryTitleHandler(root.parsed.cat)
        : ""
      color: root.selectedResult
        ? root.selectedResult.color || Theme.subtext
        : Theme.subtext
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
      font.weight: Font.Medium
    }
  }

  Text {
    width: parent.width
    text: root.sourceTextHandler()
    color: Theme.subtext
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeLarge
    wrapMode: Text.Wrap
  }

  Row {
    id: resultLine

    spacing: Math.round(6 * Theme.scale)

    Text {
      id: resultValue

      text: root.selectedResult ? String(root.selectedResult.value) : ""
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: root.resultValueSize
      font.weight: Font.Medium
    }

    Text {
      anchors.baseline: resultValue.baseline
      text: root.selectedResult
        ? root.targetSymbolHandler(root.selectedResult)
        : ""
      color: root.selectedResult
        ? root.selectedResult.color || Theme.primary
        : Theme.primary
      font.family: Theme.fontFamily
      font.pixelSize: root.resultUnitSize
      font.weight: Font.Medium
    }
  }

  Text {
    width: parent.width
    visible: text.length > 0
    text: root.selectedResult ? root.targetNameHandler(root.selectedResult) : ""
    color: Theme.subtext
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeLarge
    wrapMode: Text.Wrap
  }

  Text {
    width: parent.width
    visible: text.length > 0
    text: root.selectedResult && root.selectedResult.sub
      && String(root.selectedResult.sub).length > 0
      ? "Decimal: " + String(root.selectedResult.sub)
      : ""
    color: Theme.overlay
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize
    wrapMode: Text.Wrap
  }
}
