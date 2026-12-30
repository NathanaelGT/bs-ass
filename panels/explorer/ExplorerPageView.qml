import QtQuick
import "../../components"
import "../../components/scroll"

Item {
  id: root

  property var host: null
  property int padding: 0

  readonly property alias view: pageView
  readonly property alias scroll: pageScroll
  readonly property alias image: previewImage

  anchors.fill: parent
  visible: host.previewKind === "image"

  Flickable {
    id: pageView

    anchors.fill: parent
    visible: root.visible
    contentWidth: width
    contentHeight: height * host.previewPages
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: false
    onContentYChanged: host.requestPdfPages()

    Item {
      width: pageView.width
      height: pageView.height

      Image {
        id: previewImage

        anchors.fill: parent
        anchors.margins: root.padding
        source: (
          host.previewImagePath.length > 0
            ? host.imageUrl(
              host.previewImagePath,
              host.previewImageSource === "native"
                ? host.previewImageStamp
                : ""
            )
            : ""
        )
        fillMode: (
          implicitWidth <= width && implicitHeight <= height
            ? Image.Pad
            : Image.PreserveAspectFit
        )
        asynchronous: true
        cache: host.previewImageSource === "native"
        sourceSize.width: (
          host.previewImageSource === "thumb"
            ? 0
            : Math.max(1, Math.round(width * 2))
        )

        onStatusChanged: {
          if (host.previewKind !== "image") {
            return
          }
          if (status === Image.Loading) {
            host.previewImageState = "loading"
          } else if (status === Image.Ready) {
            host.previewImageState = "ready"
          } else if (status === Image.Error) {
            host.failImage(host.previewTarget)
          } else {
            host.previewImageState = "null"
          }
        }
      }
    }

    Repeater {
      model: host.previewPages - 1

      delegate: Item {
        id: pageItem

        required property int index
        readonly property string file: host.previewPageFiles[pageItem.index + 1] || ""

        y: (pageItem.index + 1) * pageView.height
        width: pageView.width
        height: pageView.height

        Image {
          anchors.fill: parent
          anchors.margins: root.padding
          source: pageItem.file.length > 0 ? host.imageUrl(pageItem.file, "") : ""
          fillMode: Image.PreserveAspectFit
          asynchronous: true
          cache: false
        }
      }
    }
  }

  SmoothScroll {
    id: pageScroll

    target: pageView
    snapStops: host.pageStops
    snapRows: 1
    anchors.fill: pageView
  }

  MouseArea {
    anchors.fill: pageView
    acceptedButtons: Qt.NoButton
    visible: pageView.visible && host.previewPages > 1
    onWheel: event => host.wheelScroll(pageScroll, event)
  }
}
