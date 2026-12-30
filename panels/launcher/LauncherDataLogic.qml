import QtQuick
import Quickshell
import "../../theme"
import "../../services"

QtObject {
  id: root

  function errorHex(launcher) {
    return Colors.hex(Theme.red)
  }

  function calcExpression(launcher) {
    const c = launcher.calc
    if (!c) {
      return ""
    }
    if (!c.error || c.error.end <= c.error.start) {
      return c.expression
    }
    const bad = c.expression.slice(c.error.start, c.error.end)
    return c.expression.slice(0, c.error.start) + "<font color=\""
      + launcher.errorHex() + "\">" + bad + "</font>" + c.expression.slice(c.error.end)
  }

  function appForKey(launcher, itemKey) {
    const text = String(itemKey)
    const id = text.indexOf("app:") === 0 ? text.slice(4) : ""
    for (let i = 0; i < launcher.installedApps.length; i++) {
      if (String(launcher.installedApps[i].id) === id) {
        return launcher.installedApps[i]
      }
    }
    return null
  }

  function appImagePathFor(app) {
    if (!app) {
      return ""
    }
    const raw = app.execString ? String(app.execString) : ""
    const match = raw.match(/[^\s"']+\.appimage/i)
    if (match) {
      return match[0]
    }
    const parts = app.command
    if (parts && typeof parts.length === "number") {
      for (let i = 0; i < parts.length; i++) {
        const part = String(parts[i])
        if (/\.appimage$/i.test(part)) {
          return part
        }
      }
    }
    return ""
  }

  function versionForItem(launcher, itemKey) {
    const path = launcher.appImagePathFor(launcher.appForKey(itemKey))
    return path.length > 0 ? AppImages.versionFor(path) : ""
  }

  function imageForKey(launcher, itemKey) {
    const text = String(itemKey)
    const path = text.indexOf("image:") === 0 ? text.slice(6) : ""
    for (let i = 0; i < launcher.availableImages.length; i++) {
      if (launcher.availableImages[i].path === path) {
        return launcher.availableImages[i]
      }
    }
    return null
  }

  function testAppIcon(launcher, app, itemKey) {
    const target = app ? app : launcher.appForKey(itemKey)
    const iconName = target && target.icon ? target.icon : ""
    if (iconName.length > 0 && iconName.charAt(0) === "/") {
      return "file://" + iconName
    }
    if (ThemeIcons.has(iconName)) {
      return Quickshell.iconPath(iconName, "")
    }
    const imagePath = launcher.appImagePathFor(target)
    return imagePath.length > 0 ? AppImages.iconFor(imagePath) : ""
  }

  function rowTop(launcher, index) {
    return index * (launcher.rowHeight + Theme.gap)
  }

  function isFavoritableKey(itemKey) {
    const text = String(itemKey)
    return text.indexOf("app:") === 0 || text.indexOf("image:") === 0
  }

  function indexOfKey(launcher, key) {
    for (let i = 0; i < launcher.entries.length; i++) {
      if (launcher.entries[i].itemKey === key) {
        return i
      }
    }
    return -1
  }

  function toggleFavoriteItem(launcher, itemKey) {
    const key = String(itemKey)
    Favorites.toggle(key)
    Qt.callLater(function () {
      const index = launcher.indexOfKey(key)
      if (index >= 0) {
        launcher.selectedIndex = index
      }
    })
  }

  function favoriteSelected(launcher) {
    const entry = launcher.entries[launcher.selected]
    if (!entry || !launcher.isFavoritableKey(entry.itemKey)) {
      return false
    }
    launcher.toggleFavoriteItem(entry.itemKey)
    return true
  }

  function searchPlaceholder(launcher) {
    if (launcher.pillActive) {
      return launcher.providerParams().length > 0
        ? "Search..." : "Search " + launcher.currentProvider.name + "..."
    }
    if (launcher.atMode) {
      return "Type a provider"
    }
    return "Search applications"
  }

  function atModeQuery(launcher) {
    return launcher.query.trim().toLowerCase().indexOf("@") === 0
  }

  function providerForKey(key) {
    return Providers.providerForKey(key)
  }

  function plainText(markup) {
    return String(markup === undefined || markup === null ? "" : markup)
      .replace(/<[^>]*>/g, "")
  }

  function kittyArgv(command) {
    return [
      "kitty",
      "--hold",
      "-d",
      Quickshell.env("HOME"),
      "--class",
      "command-runner",
      "-o",
      "confirm_os_window_close=0",
      "-e",
      "bash",
      "-lc",
      command
    ]
  }

  function computeInstalledApps() {
    const model = DesktopEntries.applications
    const all = model ? model.values : []
    const out = []
    for (let i = 0; i < all.length; i++) {
      if (!all[i].noDisplay) {
        out.push(all[i])
      }
    }
    return out
  }

  function computeAtMatches(launcher) {
    if (!launcher.atMode || launcher.providerMode) {
      return []
    }
    const out = []
    for (let i = 0; i < Providers.providers.length; i++) {
      if (Providers.providers[i].key.indexOf(launcher.atToken) === 0) {
        out.push(Providers.providers[i])
      }
    }
    return out
  }

  function computeActiveProviderKey(launcher) {
    const t = launcher.query.trim().toLowerCase()
    if (t.charAt(0) !== "@") {
      return ""
    }
    const token = t.slice(1).split(/\s+/)[0]
    for (let i = 0; i < Providers.providers.length; i++) {
      if (Providers.providers[i].key === token) {
        return token
      }
    }
    return ""
  }

  function computeQueryTokens(launcher) {
    const q = launcher.query.trim().toLowerCase()
    return q.length === 0 ? [] : q.split(/\s+/).filter(function (token) {
      return token.length > 0
    })
  }

  function computeAvailableImages(launcher) {
    const out = []
    const images = AppImages.available
    for (let i = 0; i < images.length; i++) {
      let clash = false
      for (let j = 0; j < launcher.installedApps.length; j++) {
        const name = launcher.installedApps[j].name
          ? launcher.installedApps[j].name.toLowerCase() : ""
        if (name === images[i].name.toLowerCase()) {
          clash = true
          break
        }
      }
      if (!clash) {
        out.push(images[i])
      }
    }
    return out
  }

  function computeResults(launcher) {
    const tokens = launcher.queryTokens
    const out = []
    const apps = launcher.installedApps
    for (let i = 0; i < apps.length; i++) {
      const scored = launcher.scoreFields(tokens, launcher.appFields(apps[i]))
      if (scored) {
        out.push({
          kind: "app",
          itemKey: "app:" + String(apps[i].id),
          label: apps[i].name ? apps[i].name : "",
          score: scored.score,
          field: scored.field
        })
      }
    }
    const images = launcher.availableImages
    for (let i = 0; i < images.length; i++) {
      const scored = launcher.scoreFields(tokens, launcher.imageFields(images[i]))
      if (scored) {
        out.push({
          kind: "appimage",
          itemKey: "image:" + images[i].path,
          label: images[i].name,
          score: scored.score,
          field: scored.field
        })
      }
    }
    out.sort(function (a, b) {
      const favorite = Favorites.has(a.itemKey) ? 1 : 0
      const other = Favorites.has(b.itemKey) ? 1 : 0
      if (favorite !== other) {
        return other - favorite
      }
      if (b.score !== a.score) {
        return b.score - a.score
      }
      return a.label.localeCompare(b.label)
    })
    return out.slice(0, 150)
  }

  function computeEntries(launcher) {
    const out = []
    if (launcher.atMode && !launcher.providerMode) {
      for (let i = 0; i < launcher.atMatches.length; i++) {
        out.push({
          kind: "provider",
          section: "",
          label: "",
          itemKey: "provider:" + launcher.atMatches[i].key,
          active: launcher.selected === out.length
        })
      }
      return out
    }
    if (launcher.providerMode) {
      for (let i = 0; i < launcher.providerRows.length; i++) {
        out.push({
          kind: "providerRow",
          section: "",
          label: "",
          itemKey: launcher.providerRows[i].key,
          active: launcher.selected === out.length
        })
      }
      return out
    }
    if (launcher.commandMode) {
      if (launcher.commandText.length > 0) {
        out.push({
          kind: "command",
          section: "",
          label: "",
          itemKey: "command",
          active: launcher.selected === 0
        })
      }
      return out
    }
    if (launcher.calc) {
      out.push({
        kind: "calc",
        section: "",
        label: "",
        itemKey: "calc",
        active: launcher.selected === 0
      })
    }
    for (let i = 0; i < launcher.results.length; i++) {
      out.push({
        kind: launcher.results[i].kind,
        section: "",
        label: "",
        itemKey: launcher.results[i].itemKey,
        active: launcher.selected === out.length
      })
    }
    return out
  }
}
