import QtQuick
import Quickshell
import Quickshell.Wayland

Item {
  id: root

  required property var panel
  required property real clipFrameY
  required property real visualY

  readonly property Region hostMask: (
    !panel.shown || panel.morphingOut || panel.morphingIn || panel.morphOwning
      ? emptyMask
      : !panel.dragActive && (panel.popupOpen || panel.typingActive)
        ? fullMask : cardMask
  )

  Region {
    id: emptyMask
  }

  Region {
    id: cardMask

    readonly property real cardTop: root.clipFrameY + root.visualY + panel.shadowPad

    x: panel.cardX - panel.cornerRadius
    y: Math.max(root.clipFrameY, cardTop)
    width: panel.cardWidth + panel.cornerRadius * 2
    height: Math.max(0, cardTop + panel.cardHeight - y)
    radius: panel.cornerRadius
  }

  Region {
    id: fullMask

    x: 0
    y: 0
    width: panel.width
    height: panel.height
  }
}
