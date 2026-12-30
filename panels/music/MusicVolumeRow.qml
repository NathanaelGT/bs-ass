import QtQuick
import "../../theme"
import "../../components"
import "../../services"
import "../../services/music"

Item {
  id: root

  property var panel

  width: parent.width
  height: s(34)
  implicitHeight: visible ? height : 0
  visible: Mpd.connected

  function s(n) {
    return Math.round(n * Theme.scale)
  }

  function routeAnchor() {
    return deviceBtn
  }

  Row {
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width
    spacing: s(7)

    Item {
      id: volumeItem
      property int prevVol: 50

      width: parent.width
      height: s(32)
      opacity: Mpd.streamStable ? 1 : 0.45

      Rectangle {
        id: volIcon

        width: s(20)
        height: s(20)
        radius: width / 2
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        color: volIconHover.containsMouse ? Theme.surfaceHigher : "transparent"

        Text {
          anchors.centerIn: parent
          text: Mpd.displayVolume === 0 || !Mpd.streamStable
            ? Icons.get("volume-off")
            : Icons.get("volume")
          font.family: Theme.iconFamily
          font.pixelSize: s(14)
          color: Theme.text
        }

        MouseArea {
          id: volIconHover

          anchors.fill: parent
          enabled: Mpd.streamStable
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            if (Mpd.volume > 0) {
              volumeItem.prevVol = Mpd.volume
              Mpd.setVolume(0)
            } else {
              Mpd.setVolume(volumeItem.prevVol > 0 ? volumeItem.prevVol : 50)
            }
          }
        }
      }

      Slider {
        id: volSlider

        anchors.left: volIcon.right
        anchors.leftMargin: s(6)
        anchors.right: volValueWrap.left
        anchors.rightMargin: s(6)
        anchors.verticalCenter: parent.verticalCenter
        enabled: Mpd.streamStable
        wave: false
        node: Mpd.streamNode
        value: Mpd.displayVolume / 100
        fillColor: Theme.mauve
        trackColor: Theme.surface
        onMoved: v => Mpd.setVolume(v * 100)
        onWheeled: delta => root.panel.wheelVolume(delta)
      }

      Item {
        id: volValueWrap

        width: volEditor.width + s(8)
        height: s(20)
        anchors.right: deviceBtn.left
        anchors.rightMargin: s(4)
        anchors.verticalCenter: parent.verticalCenter

        Rectangle {
          anchors.fill: parent
          radius: height / 2
          color: volValueHover.containsMouse || volEditor.editing
            ? Theme.surfaceHigher
            : "transparent"
        }

        MouseArea {
          id: volValueHover

          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.NoButton
          cursorShape: volEditor.editing ? Qt.IBeamCursor : Qt.PointingHandCursor
        }

        EditablePercent {
          id: volEditor

          anchors.centerIn: parent
          percent: Mpd.displayVolume
          maximum: 100
          textColor: Theme.text
          onEdited: value => Mpd.setVolume(value)
          onWheeled: delta => root.panel.wheelVolume(delta)
          onEditingChanged: {
            if (editing) {
              root.panel.activeEditor = volEditor
            } else if (root.panel.activeEditor === volEditor) {
              root.panel.activeEditor = null
            }
          }
        }
      }

      Rectangle {
        id: deviceBtn

        width: s(20)
        height: s(20)
        radius: width / 2
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        color: routeHover.containsMouse || root.panel.popupOpen
          ? Theme.surfaceHigher
          : "transparent"
        opacity: Mpd.streamStable ? 1 : 0.45

        Text {
          anchors.centerIn: parent
          text: Icons.get("devices")
          font.family: Theme.iconFamily
          font.pixelSize: s(12)
          color: root.panel.routeTargetName() !== "" ? Theme.mauve : Theme.text
        }

        MouseArea {
          id: routeHover

          anchors.fill: parent
          enabled: Mpd.streamStable
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.panel.openRoute(deviceBtn)
        }
      }
    }
  }
}
