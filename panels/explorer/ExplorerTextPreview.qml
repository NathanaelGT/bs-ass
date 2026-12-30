import QtQuick
import "../../theme"
import "../../components"
import "../../components/scroll"

Item {
  id: root

  property var host: null
  property int padding: 0

  readonly property alias preview: textPreview
  readonly property alias scroll: textPreviewScroll
  readonly property alias body: textBody
  readonly property alias metrics: textMetrics

  anchors.top: parent.top
  anchors.left: parent.left
  anchors.right: parent.right
  anchors.leftMargin: root.padding
  anchors.rightMargin: root.padding
  height: host.textVisibleLines * host.textLineHeight
  visible: host.previewKind === "text"

  Flickable {
    id: textPreview

    anchors.fill: parent
    visible: root.visible
    contentWidth: width
    contentHeight: textBody.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: false
    onContentYChanged: host.loadMoreText()

    Text {
      id: textGutter

      width: Math.max(implicitWidth, Math.ceil(textMetrics.advanceWidth("0000")))
      text: host.textLineNumbers
      textFormat: Text.PlainText
      color: Theme.overlay
      font: textBody.font
      lineHeightMode: Text.FixedHeight
      lineHeight: host.textLineHeight
      horizontalAlignment: Text.AlignRight
    }

    TextEdit {
      id: textBody

      x: textGutter.width + Math.round(10 * Theme.scale)
      width: textPreview.width - x
      height: contentHeight
      text: host.previewText
      textFormat: TextEdit.RichText
      readOnly: true
      selectByMouse: false
      activeFocusOnPress: false
      color: Theme.text
      font.family: "Noto Sans Mono"
      font.pixelSize: Math.round(11 * Theme.scale)
      wrapMode: TextEdit.NoWrap
    }

    FontMetrics {
      id: textMetrics

      font: textBody.font
    }
  }

  SmoothScroll {
    id: textPreviewScroll

    target: textPreview
    snapStops: host.textLineStops
    snapRows: host.textScrollLines
    anchors.fill: textPreview
  }

  MouseArea {
    anchors.fill: textPreview
    acceptedButtons: Qt.NoButton
    visible: textPreview.visible
    onWheel: event => host.wheelScroll(textPreviewScroll, event)
  }
}
