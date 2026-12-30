import QtQuick
import "../../theme"
import "../../components"

Item {
  id: root

  property var panel
  readonly property var breadcrumb: panel ? panel.breadcrumb : []
  readonly property bool isLastPath: root.breadcrumb.length > 0

  clip: true

  function s(n) {
    return Math.round(n * Theme.scale)
  }

  function reviveItem(store, dying, key, comp, props) {
    let it = store[key]
    if (!it && dying[key]) {
      it = dying[key]
      delete dying[key]
      store[key] = it
      it.fadeIn()
    } else if (!it) {
      it = comp.createObject(crumbRow, props)
      store[key] = it
      it.opacity = 0
      it.fadeIn()
    }
    return it
  }

  function syncCrumbs() {
    if (!root.panel) {
      return
    }
    const want = root.breadcrumb
    const alive = {}
    for (let i = 0; i < want.length; i++) {
      alive[want[i].path] = true
    }
    for (const path in root.panel.crumbItems) {
      if (!alive[path]) {
        const gone = root.panel.crumbItems[path]
        gone.fadeOut()
        root.panel.dyingCrumbs[path] = gone
        delete root.panel.crumbItems[path]
      }
    }
    for (const path in root.panel.sepItems) {
      if (!alive[path]) {
        const gone = root.panel.sepItems[path]
        gone.fadeOut()
        root.panel.dyingSeps[path] = gone
        delete root.panel.sepItems[path]
      }
    }
    for (let i = 0; i < want.length; i++) {
      const seg = want[i]
      if (i > 0) {
        root.reviveItem(root.panel.sepItems, root.panel.dyingSeps, seg.path, sepComp, {
          path: seg.path
        })
      }
      root.reviveItem(root.panel.crumbItems, root.panel.dyingCrumbs, seg.path, crumbComp, {
        path: seg.path,
        segLabel: seg.label
      })
    }
    for (let i = 0; i < want.length; i++) {
      if (i > 0) {
        root.panel.sepItems[want[i].path].parent = null
      }
      root.panel.crumbItems[want[i].path].parent = null
    }
    for (let i = 0; i < want.length; i++) {
      if (i > 0) {
        root.panel.sepItems[want[i].path].parent = crumbRow
      }
      root.panel.crumbItems[want[i].path].parent = crumbRow
    }
    for (const path in root.panel.dyingCrumbs) {
      const sep = root.panel.dyingSeps[path]
      if (sep) {
        sep.parent = null
        sep.parent = crumbRow
      }
      const gone = root.panel.dyingCrumbs[path]
      gone.parent = null
      gone.parent = crumbRow
    }
  }

  onBreadcrumbChanged: syncCrumbs()

  Row {
    id: crumbRow

    anchors.verticalCenter: parent.verticalCenter
    x: Math.min(0, root.width - crumbRow.width)
    spacing: root.s(2)
  }

  Component {
    id: crumbComp

    Text {
      id: crumbItem

      property string path
      property string segLabel
      property bool removing: false
      readonly property bool isLast: root.isLastPath
        && root.breadcrumb[root.breadcrumb.length - 1].path === crumbItem.path

      anchors.verticalCenter: parent ? parent.verticalCenter : undefined
      text: segLabel
      color: isLast ? Theme.text : Theme.subtext
      font.family: "monospace"
      font.pixelSize: root.s(9)
      font.bold: isLast

      function fadeIn() {
        removing = false
        crumbOut.stop()
        crumbIn.restart()
      }

      function fadeOut() {
        removing = true
        crumbIn.stop()
        crumbOut.restart()
      }

      NumberAnimation {
        id: crumbIn

        target: crumbItem
        property: "opacity"
        to: 1
        duration: 160
        easing.type: Easing.OutCubic
      }

      NumberAnimation {
        id: crumbOut

        target: crumbItem
        property: "opacity"
        to: 0
        duration: 160
        easing.type: Easing.OutCubic
        onStopped: if (crumbItem.removing) {
          delete root.panel.dyingCrumbs[crumbItem.path]
          crumbItem.destroy()
        }
      }

      MouseArea {
        anchors.fill: parent
        enabled: !crumbItem.isLast
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.panel.goTo(crumbItem.path)
      }
    }
  }

  Component {
    id: sepComp

    Text {
      id: crumbSep

      property string path
      property bool removing: false

      anchors.verticalCenter: parent ? parent.verticalCenter : undefined
      text: " / "
      color: Theme.subtext
      font.family: "monospace"
      font.pixelSize: root.s(9)

      function fadeIn() {
        removing = false
        sepOut.stop()
        sepIn.restart()
      }

      function fadeOut() {
        removing = true
        sepIn.stop()
        sepOut.restart()
      }

      NumberAnimation {
        id: sepIn

        target: crumbSep
        property: "opacity"
        to: 1
        duration: 160
        easing.type: Easing.OutCubic
      }

      NumberAnimation {
        id: sepOut

        target: crumbSep
        property: "opacity"
        to: 0
        duration: 160
        easing.type: Easing.OutCubic
        onStopped: if (crumbSep.removing) {
          delete root.panel.dyingSeps[crumbSep.path]
          crumbSep.destroy()
        }
      }
    }
  }
}
