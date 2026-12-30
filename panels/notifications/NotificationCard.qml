import QtQuick
import QtQuick.Effects
import "../../theme"
import "../../components"
import "../../services"
import "../../services/notifications"

Rectangle {
  id: root

  property var row
  property var metrics

  width: parent.width
  height: innerCol.implicitHeight + metrics.cardPad * 2
  radius: Math.round(12 * Theme.scale)
  color: Theme.surface
  antialiasing: true

  Column {
    id: innerCol

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: metrics.cardPad
    spacing: metrics.memberGap

    Repeater {
      model: root.row.modelData.members

      delegate: Column {
        required property var modelData
        required property int index

        width: innerCol.width
        spacing: root.metrics.memberGap

        Item {
          width: parent.width
          height: Math.max(leadThumb.visible ? leadThumb.height : 0,
            blockBody.implicitHeight, blockTime.implicitHeight)

          Rectangle {
            id: leadThumb

            visible: index === 0 && root.row.thumbVisible
            anchors.left: parent.left
            anchors.top: parent.top
            width: root.metrics.thumbSize
            height: width
            radius: Math.round(10 * Theme.scale)
            color: Theme.surfaceHigh
            clip: true

            Loader {
              anchors.fill: parent
              active: leadThumb.visible

              sourceComponent: Item {
                Item {
                  anchors.fill: parent
                  layer.enabled: true
                  layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: leadThumbMask
                    maskSpreadAtMin: 1.0
                    maskThresholdMin: 0.5
                  }

                  Image {
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(leadThumb.width, leadThumb.height)
                    source: root.row.lead.active ? root.row.lead.imageSource
                      : NotifStore.imageUrlFor(root.row.lead.id) || ""
                    visible: root.row.lead.active || source !== ""
                  }
                }

                Rectangle {
                  id: leadThumbMask

                  anchors.fill: parent
                  visible: false
                  radius: leadThumb.radius
                  color: "white"
                  antialiasing: true
                  layer.enabled: true
                }

                Spinner {
                  anchors.centerIn: parent
                  visible: !root.row.lead.active
                    && NotifStore.imageUrlFor(root.row.lead.id) === ""
                  running: visible
                }
              }
            }
          }

          Text {
            id: blockTime

            anchors.right: parent.right
            anchors.top: parent.top
            text: root.metrics.timeText(root.row.modelData.members, index)
            color: Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
          }

          Column {
            id: blockBody

            anchors.left: leadThumb.visible ? leadThumb.right : parent.left
            anchors.leftMargin: leadThumb.visible ? root.metrics.thumbGap : 0
            anchors.right: blockTime.left
            anchors.rightMargin: root.metrics.timeGap
            anchors.top: parent.top
            spacing: Math.round(2 * Theme.scale)

            Text {
              width: parent.width
              visible: text.length > 0
              text: modelData.body
              color: Theme.text
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSizeSmall
              wrapMode: Text.WordWrap
              maximumLineCount: root.metrics.bodyLines(modelData)
              elide: Text.ElideRight
            }
          }
        }

        Rectangle {
          visible: index < root.row.modelData.members.length - 1
          width: parent.width
          height: root.metrics.separatorHeight
          color: Theme.surfaceHigher
        }
      }
    }

    Row {
      visible: root.row.active && root.row.lead.actionTexts.length > 0
      spacing: Math.round(6 * Theme.scale)

      Repeater {
        model: Math.min(3, root.row.lead.actionTexts.length)

        delegate: BarButton {
          required property int modelData

          implicitWidth: actionLabel.implicitWidth + Math.round(16 * Theme.scale)
          onClicked: root.row.beginClose(modelData)
          Text {
            id: actionLabel

            anchors.centerIn: parent
            text: root.row.lead.actionTexts[modelData]
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
          }
        }
      }
    }
  }
}
