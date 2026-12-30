import QtQuick
import "../../theme"
import ".."

Item {
  id: root

  property int panePad: 0
  property bool searching: false
  property bool debouncedSearch: false
  property string trimmedInput: ""
  property bool hasError: false
  property string sessionError: ""
  property string errorHint: ""
  property bool showRetry: true
  property bool noResults: false
  property bool showNoResultsIcon: true
  property string noResultsNoun: "entries"
  property string noResultsHint: ""
  property string hintTitle: ""
  property string hintBody: ""
  property bool showList: false

  signal retryRequested()

  Item {
    anchors.centerIn: parent
    width: parent.width - root.panePad * 2
    height: loadingCol.implicitHeight
    visible: root.searching && root.debouncedSearch

    Column {
      id: loadingCol

      width: parent.width
      spacing: Theme.gap

      Item {
        width: parent.width
        height: loadingSpinner.implicitHeight

        Spinner {
          id: loadingSpinner

          anchors.centerIn: parent
          running: root.searching && root.debouncedSearch
        }
      }

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: "Looking up \"" + root.trimmedInput + "\""
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
      }
    }
  }

  Item {
    anchors.centerIn: parent
    width: parent.width - root.panePad * 2
    height: errorCol.implicitHeight
    visible: root.hasError

    Column {
      id: errorCol

      width: parent.width
      spacing: Theme.gap

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: root.sessionError
        color: Theme.red
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge
      }

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: root.errorHint
        color: Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
      }

      Item {
        width: parent.width
        visible: root.showRetry
        height: root.showRetry ? retryButton.height : 0

        ProviderActionButton {
          id: retryButton

          anchors.centerIn: parent
          label: "Retry"
          glyph: "refresh"
          onClicked: root.retryRequested()
        }
      }
    }
  }

  Item {
    anchors.centerIn: parent
    width: parent.width - root.panePad * 2
    height: noResultsCol.implicitHeight
    visible: root.noResults

    Column {
      id: noResultsCol

      width: parent.width
      spacing: Theme.gap

      Item {
        width: parent.width
        visible: root.showNoResultsIcon
        height: root.showNoResultsIcon ? noResultsIcon.implicitHeight : 0

        Icon {
          id: noResultsIcon

          anchors.centerIn: parent
          name: "search"
          color: Theme.overlay
          font.pixelSize: Math.round(24 * Theme.scale)
        }
      }

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: "No " + root.noResultsNoun + " for \"" + root.trimmedInput + "\""
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge
      }

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: root.noResultsHint
        color: Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
      }
    }
  }

  Item {
    anchors.centerIn: parent
    width: parent.width - root.panePad * 2
    height: hintCol.implicitHeight
    visible: root.trimmedInput.length === 0 && !root.showList

    Column {
      id: hintCol

      width: parent.width
      spacing: Theme.gap

      Item {
        width: parent.width
        height: hintIcon.implicitHeight

        Icon {
          id: hintIcon

          anchors.centerIn: parent
          name: "search"
          color: Theme.primary
          font.pixelSize: Math.round(26 * Theme.scale)
        }
      }

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: root.hintTitle
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Medium
      }

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: root.hintBody
        color: Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
      }
    }
  }
}
