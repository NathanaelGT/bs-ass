import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Notifications
import "../../theme"
import "../../components"
import "../../services"
import "../../services/notifications"

Column {
  id: root

  property var host

  readonly property bool bodyVisible: bodyLabel.visible
  readonly property real bodyHeight: bodyLabel.height
  anchors.left: parent.left
  anchors.leftMargin: host.pad
  anchors.right: parent.right
  anchors.rightMargin: host.pad
  anchors.top: parent.top
  anchors.topMargin: host.pillY + Theme.capsuleThickness + host.pad
  spacing: Math.round(10 * Theme.scale)
  opacity: host.detailOpen ? host.swapOpacity : 0

  Behavior on opacity {
    NumberAnimation {
      duration: 140
      easing.type: Easing.OutCubic
    }
  }

  Item {
    width: parent.width
    height: Math.max(thumb.visible ? thumb.height : 0,
      bodyLabel.visible ? bodyLabel.implicitHeight : 0)
    visible: host.hasBody || host.hasImage

    Item {
      id: thumb

      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      visible: host.hasImage
      width: Math.round(56 * Theme.scale)
      height: width

      Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
          maskEnabled: true
          maskSource: thumbMask
          maskSpreadAtMin: 1.0
          maskThresholdMin: 0.5
        }

        Image {
          id: thumbImage

          anchors.fill: parent
          sourceSize: Qt.size(width, height)
          fillMode: Image.PreserveAspectCrop
          source: host.displayed !== null ? host.displayed.image : ""
        }
      }

      Rectangle {
        id: thumbMask

        anchors.fill: parent
        visible: false
        radius: Math.round(6 * Theme.scale)
        color: "white"
        antialiasing: true
        layer.enabled: true
      }
    }

    Text {
      id: bodyLabel

      anchors.left: thumb.visible ? thumb.right : parent.left
      anchors.leftMargin: thumb.visible ? Math.round(12 * Theme.scale) : 0
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      visible: host.hasBody
      text: host.displayed !== null ? host.displayed.body : ""
      color: Theme.subtext
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
      wrapMode: Text.WordWrap
      maximumLineCount: host.hasRows ? 3 : 6
      elide: Text.ElideRight
    }
  }

  Flow {
    width: parent.width
    spacing: Math.round(6 * Theme.scale)
    visible: host.actionCount > 0

    Repeater {
      model: host.actionCount

      delegate: BarButton {
        required property int modelData

        implicitHeight: Math.round(26 * Theme.scale)
        implicitWidth: actionLabel.implicitWidth + Math.round(16 * Theme.scale)
        fill: Theme.primary
        hoverFill: Qt.lighter(Theme.primary, 1.15)
        onClicked: host.invokeAction(modelData)

        Text {
          id: actionLabel

          anchors.centerIn: parent
          text: host.displayed !== null
            && host.displayed.actions.length > modelData
            ? host.displayed.actions[modelData] : ""
          color: Theme.onAccent
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
        }
      }
    }
  }

  Column {
    width: parent.width
    spacing: Math.round(2 * Theme.scale)
    visible: host.hasRows

    Repeater {
      model: host.rows

      delegate: Item {
        id: rowItem

        required property var modelData
        required property int index

        width: root.width
        height: Theme.bannerRowHeight
        opacity: 0

        function reveal() {
          rowItem.opacity = 0
          rowReveal.restart()
        }

        Component.onCompleted: rowItem.reveal()
        onModelDataChanged: rowItem.reveal()

        SequentialAnimation {
          id: rowReveal

          PauseAnimation {
            duration: rowItem.index * 30
          }

          NumberAnimation {
            target: rowItem
            property: "opacity"
            to: 1
            duration: 150
            easing.type: Easing.OutCubic
          }
        }

        Rectangle {
          anchors.fill: parent
          radius: Theme.rowRadius
          color: rowMouse.containsMouse ? Theme.surfaceHigh : "transparent"

          Behavior on color {
            ColorAnimation {
              duration: 100
            }
          }
        }

        Image {
          id: rowIcon

          anchors.left: parent.left
          anchors.leftMargin: Math.round(6 * Theme.scale)
          anchors.verticalCenter: parent.verticalCenter
          width: Math.round(19 * Theme.scale)
          height: width
          sourceSize: Qt.size(width, height)
          source: Quickshell.iconPath(AppIcons.forNotification(
            rowItem.modelData.n.appIcon, rowItem.modelData.n.desktopEntry,
            rowItem.modelData.n.appName), "dialog-information")
        }

        Column {
          anchors.left: rowIcon.right
          anchors.leftMargin: Math.round(8 * Theme.scale)
          anchors.right: rowDot.left
          anchors.rightMargin: Math.round(8 * Theme.scale)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Math.round(1 * Theme.scale)

          Text {
            width: parent.width
            text: rowItem.modelData.n.appName
            color: Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            elide: Text.ElideRight
          }

          Text {
            width: parent.width
            text: rowItem.modelData.n.summary
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            elide: Text.ElideRight
          }
        }

        Rectangle {
          id: rowDot

          visible: rowItem.modelData.n.urgency === NotificationUrgency.Critical
          anchors.right: parent.right
          anchors.rightMargin: Math.round(8 * Theme.scale)
          anchors.verticalCenter: parent.verticalCenter
          width: Math.round(6 * Theme.scale)
          height: width
          radius: width / 2
          color: Theme.red
        }

        MouseArea {
          id: rowMouse

          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          onClicked: e => e.button === Qt.LeftButton
            ? Notifs.selectBanner(rowItem.modelData)
            : rowItem.modelData.n.dismiss()
        }
      }
    }
  }

  Item {
    id: moreRow

    width: parent.width
    height: host.more > 0 ? Theme.bannerRowHeight : 0
    visible: host.more > 0
    opacity: 0

    Component.onCompleted: moreReveal.restart()
    onVisibleChanged: if (visible) {
      opacity = 0
      moreReveal.restart()
    }

    SequentialAnimation {
      id: moreReveal

      PauseAnimation {
        duration: host.rows.length * 30
      }

      NumberAnimation {
        target: moreRow
        property: "opacity"
        to: 1
        duration: 150
        easing.type: Easing.OutCubic
      }
    }

    Rectangle {
      anchors.fill: parent
      radius: Theme.rowRadius
      color: moreMouse.containsMouse ? Theme.surfaceHigh : "transparent"

      Behavior on color {
        ColorAnimation {
          duration: 100
        }
      }
    }

    Text {
      anchors.left: parent.left
      anchors.leftMargin: Math.round(8 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      text: "+" + host.more + " more"
      color: Theme.primary
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
    }

    MouseArea {
      id: moreMouse

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: host.openNotifications()
    }
  }
}
