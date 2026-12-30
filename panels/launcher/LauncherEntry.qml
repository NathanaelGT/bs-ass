import QtQuick
import Quickshell
import "../../theme"
import "../../components"
import "../../services"

Item {
  id: root

  property var launcher: null
  required property int index
  required property string key
  required property string kind
  required property string section
  required property string label
  required property string itemKey
  required property bool active

  property int iconTries: 0
  readonly property bool isCalc: kind === "calc"
  readonly property bool isImage: kind === "appimage"
  readonly property bool isProvider: kind === "provider"
  readonly property bool isProviderRow: kind === "providerRow"
  readonly property var providerRow: root.isProviderRow
    ? launcher.providerRowFor(itemKey) : null
  readonly property bool hasBadge: root.providerRow !== null
    && root.providerRow.badge.length > 0
  readonly property bool providerTitleRich: root.providerRow !== null
    && root.providerRow.titleRich
  readonly property bool providerSubtitleRich: root.providerRow !== null
    && root.providerRow.subtitleRich
  readonly property color providerTitleColor: root.providerRow
    ? root.providerRow.titleColor : Theme.text
  readonly property color providerSubtitleColor: root.providerRow
    ? root.providerRow.subtitleColor : Theme.overlay
  readonly property color providerBadgeColor: root.providerRow
    ? root.providerRow.badgeColor : Theme.surfaceHigh
  readonly property bool calcError: kind === "calc" && !!launcher.calc
    && !!launcher.calc.error
  readonly property var app: kind === "app" ? launcher.appForKey(itemKey) : null
  readonly property var image: kind === "appimage" ? launcher.imageForKey(itemKey) : null
  readonly property string appVersion: root.kind === "app"
    ? launcher.versionForItem(itemKey) : ""
  readonly property string resolvedIcon: root.image
    ? AppImages.iconFor(root.image.path) : ""
  readonly property string imageName: root.image
    ? AppImages.nameFor(root.image.path) : ""
  readonly property string imageVersion: root.image
    ? AppImages.versionFor(root.image.path) : ""
  readonly property string placeholderIcon: root.isImage
    ? Quickshell.iconPath("application-vnd.appimage", "application-x-executable") : ""
  readonly property bool twoLine: root.isCalc || root.isImage || root.isProviderRow
    || root.isProvider || root.appVersion.length > 0
  readonly property bool favoritable: root.kind === "app" || root.isImage
  readonly property bool favorite: root.favoritable && Favorites.has(root.itemKey)
  readonly property int textRightMargin: root.favoritable
    ? launcher.rowTextRight : launcher.iconInset
  readonly property string subtitle: {
    if (root.isCalc) {
      return launcher.calcExpression()
    }
    if (root.isProviderRow) {
      return root.providerRow ? root.providerRow.subtitle : ""
    }
    if (root.isProvider) {
      const provider = launcher.providerForKey(String(itemKey).slice(9))
      return provider ? provider.desc : ""
    }
    if (root.isImage) {
      return root.imageVersion.length > 0
        ? root.imageVersion : (root.image ? root.image.detail : "")
    }
    return root.appVersion
  }
  readonly property string imageSource: {
    launcher.iconRefreshTick
    if (root.kind === "app") {
      return launcher.testAppIcon(root.app, itemKey)
    }
    if (root.isProviderRow) {
      return root.providerRow ? root.providerRow.image : ""
    }
    if (root.isProvider) {
      const provider = launcher.providerForKey(String(itemKey).slice(9))
      return provider ? provider.logo : ""
    }
    if (root.isImage) {
      return root.resolvedIcon.length > 0 ? root.resolvedIcon : root.placeholderIcon
    }
    return ""
  }
  readonly property bool showsImage: root.imageSource.length > 0
    && rowIcon.status !== Image.Error
  readonly property string glyphName: {
    if (root.isProviderRow) {
      return root.providerRow ? root.providerRow.glyph : ""
    }
    if (root.isCalc) {
      return "calculator"
    }
    if (root.kind === "command") {
      return "terminal"
    }
    return root.isProvider ? "search" : "app-window"
  }
  readonly property string title: {
    if (kind === "calc") {
      return launcher.calc && launcher.calc.value !== null
        ? launcher.formatDisplay(launcher.calc.value) : ""
    }
    if (kind === "command") {
      return launcher.commandText
    }
    if (kind === "providerRow") {
      return root.providerRow ? root.providerRow.title : ""
    }
    if (kind === "provider") {
      const provider = launcher.providerForKey(String(itemKey).slice(9))
      return provider ? provider.name : ""
    }
    if (kind === "appimage") {
      return root.imageName.length > 0
        ? root.imageName : (root.image ? root.image.name : "")
    }
    return root.app && root.app.name ? root.app.name : ""
  }

  onImageSourceChanged: root.iconTries = 0

  Timer {
    id: iconRetry

    interval: 600
    onTriggered: {
      rowIcon.source = Qt.binding(function () {
        return root.imageSource
      })
    }
  }

  width: launcher.list.width
  height: launcher.rowHeight

  Rectangle {
    anchors.fill: parent
    radius: Theme.rowRadius
    color: root.active || rowMouse.containsMouse || star.hovered
      ? Theme.surface : "transparent"

    Item {
      id: iconSlot

      anchors.left: parent.left
      anchors.leftMargin: launcher.iconInset
      anchors.verticalCenter: parent.verticalCenter
      width: launcher.iconSlotSize
      height: width

      Image {
        id: rowIcon

        anchors.fill: parent
        visible: root.showsImage
        sourceSize: Qt.size(width, height)
        source: root.imageSource
        onStatusChanged: if (status === Image.Error
          && root.imageSource.length > 0 && root.iconTries < 3) {
          root.iconTries += 1
          source = ""
          iconRetry.restart()
        }
      }

      Icon {
        anchors.centerIn: parent
        visible: !root.showsImage && !root.hasBadge
        name: root.glyphName
        font.pixelSize: Math.round(20 * Theme.scale)
      }

      Rectangle {
        anchors.centerIn: parent
        visible: root.hasBadge
        width: launcher.iconSlotSize
        height: width
        radius: Math.round(8 * Theme.scale)
        color: root.providerRow
          ? Qt.alpha(root.providerBadgeColor, 0.5) : "transparent"

        Text {
          anchors.centerIn: parent
          text: root.providerRow ? root.providerRow.badge : ""
          color: Theme.text
          font.family: Theme.fontFamily
          font.pixelSize: Math.round(13 * Theme.scale)
          font.bold: true
        }
      }
    }

    Column {
      anchors.left: iconSlot.right
      anchors.leftMargin: launcher.textGap
      anchors.right: parent.right
      anchors.rightMargin: root.textRightMargin
      anchors.verticalCenter: parent.verticalCenter
      spacing: Math.round(2 * Theme.scale)
      visible: root.twoLine

      Text {
        width: parent.width
        visible: !root.calcError
        text: root.title
        textFormat: root.isProviderRow
          ? (root.providerTitleRich ? Text.StyledText : Text.PlainText)
          : Text.PlainText
        color: root.isProviderRow ? root.providerTitleColor : Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        elide: Text.ElideRight
        maximumLineCount: 1
      }

      Text {
        width: parent.width
        text: root.subtitle
        textFormat: root.isProviderRow
          ? (root.providerSubtitleRich ? Text.StyledText : Text.PlainText)
          : (root.isCalc ? Text.StyledText : Text.PlainText)
        color: root.isProviderRow ? root.providerSubtitleColor : Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: root.isCalc ? Theme.fontSizeSmall : launcher.subtitleSize
        elide: Text.ElideRight
        maximumLineCount: 1
      }

      Item {
        width: parent.width
        height: caretGlyph.implicitHeight
        visible: root.calcError

        Text {
          id: caretGlyph

          x: exprMetrics.width
          text: "^"
          color: Theme.red
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
        }
      }
    }

    TextMetrics {
      id: exprMetrics

      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
      text: root.calcError
        ? launcher.calc.expression.substring(0, launcher.calc.error.start) : ""
    }

    Text {
      anchors.left: iconSlot.right
      anchors.leftMargin: launcher.textGap
      anchors.right: parent.right
      anchors.rightMargin: root.textRightMargin
      anchors.verticalCenter: parent.verticalCenter
      visible: !root.twoLine
      text: root.title
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSize
      elide: Text.ElideRight
      maximumLineCount: 1
    }
  }

  MouseArea {
    id: rowMouse

    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: launcher.activateIndex(root.index)
  }

  IconButton {
    id: star

    anchors.right: parent.right
    anchors.rightMargin: launcher.iconInset
    anchors.verticalCenter: parent.verticalCenter
    visible: root.favoritable
    size: launcher.starSize
    glyphSize: Math.round(16 * Theme.scale)
    name: root.favorite ? "star-filled" : "star"
    iconColor: root.favorite ? Theme.yellow : (hovered ? Theme.text : Theme.overlay)
    hoverColor: "transparent"
    onClicked: launcher.toggleFavoriteItem(root.itemKey)
  }
}
