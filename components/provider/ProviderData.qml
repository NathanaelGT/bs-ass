import QtQuick

QtObject {
  id: root

  property var view: null

  readonly property var session: root.view && root.view.launcher
    ? root.view.launcher.providerSession
    : ({
        loading: false,
        error: "",
        results: []
      })
  readonly property var results: root.view.settled
    && String(root.view.session.error || "").length === 0
    ? (root.view.session.results || [])
    : []
  readonly property bool noResults: root.view.settled
    && String(root.view.session.error || "").length === 0
    && root.view.results.length === 0
  readonly property var sideRows: {
    const out = []
    if (!root.view.items || root.view.items.length === undefined) {
      return out
    }
    for (let i = 0; i < root.view.items.length; i++) {
      const item = root.view.items[i]
      const title = root.view.itemTitle(item)
      out.push({
        key: String(i) + ":" + title,
        title: title,
        trailing: root.view.itemTrailing(item),
        color: root.view.itemColor(item),
        dot: root.view.itemDots
      })
    }
    return out
  }
  readonly property var selectedItem: {
    if (!root.view.showList) {
      return null
    }
    if (root.view.selectedIndex >= 0 && root.view.selectedIndex < root.view.items.length) {
      return root.view.items[root.view.selectedIndex]
    }
    return root.view.items[0]
  }
  readonly property var sideStops: {
    const out = []
    for (let i = 0; i < root.view.sideRows.length; i++) {
      out.push(i * root.view.rowStride)
    }
    return out
  }
}
