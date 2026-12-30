import QtQuick
import "../../services"
import "../../services/PercentCode.js" as PercentCode

QtObject {
  id: root

  property var panel: null

  function syncRowKeys() {
    const keys = ConnectedDevices.devices.map(d => d.key)
    if (keys.join("\n") !== panel.rowKeys.join("\n")) {
      panel.rowKeys = keys
    }
  }

  function markSeen(key, text) {
    DeviceMessages.mark(key, text, panel.open)
  }

  function batteryGlyph(battery) {
    if (battery.charging) {
      return "battery-charging"
    }
    if (battery.level !== "") {
      return ({
          Full: "battery-4",
          High: "battery-3",
          Normal: "battery-2",
          Low: "battery-1"
        })[battery.level] || "battery"
    }
    if (battery.pct >= 80) {
      return "battery-4"
    }
    if (battery.pct >= 55) {
      return "battery-3"
    }
    if (battery.pct >= 30) {
      return "battery-2"
    }
    if (battery.pct >= 10) {
      return "battery-1"
    }
    return "battery"
  }

  function batteryText(battery) {
    return battery.level !== "" ? battery.level : battery.pct + "%"
  }

  function runAction(key, actionKey) {
    const device = ConnectedDevices.find(key)
    const driver = Drivers.driverFor(device)
    return driver ? driver.run(device, actionKey) : false
  }

  function editAction(key, actionKey, value) {
    const device = ConnectedDevices.find(key)
    const driver = Drivers.driverFor(device)
    return driver ? driver.edit(device, actionKey, value) : false
  }

  function actionGroups(actions) {
    const groups = []
    for (let i = 0; i < actions.length; i++) {
      const label = actions[i].group || ""
      const last = groups[groups.length - 1]
      if (last && last.label === label) {
        last.actions.push(actions[i])
      } else {
        groups.push({
          label: label,
          actions: [actions[i]]
        })
      }
    }
    return groups
  }

  function droppable(key) {
    const device = ConnectedDevices.find(key)
    const driver = Drivers.driverFor(device)
    return !!driver && !!driver.drop
  }

  function isLinkDrag(drag) {
    return !panel.isImage(drag) && drag.urls.length > 0 &&
      drag.urls.every(url => /^https?:/i.test(String(url)))
  }

  function linkTargets(key) {
    const driver = Drivers.driverFor(ConnectedDevices.find(key))
    return panel.dropLink && driver && driver.linkTargets ? driver.linkTargets : []
  }

  function isImage(drop) {
    return drop.formats.some(f => f.indexOf("image/") === 0)
  }

  function mozString(drop, format) {
    return drop.formats.indexOf(format) >= 0 ?
      String(drop.getDataAsString(format)).replace(/\u0000/g, "") : ""
  }

  function isInline(url) {
    return !/^(https?|file):/i.test(url)
  }

  function imageName(drop, url) {
    if (!panel.isImage(drop)) {
      return ""
    }
    const base = url.replace(/[?#].*$/, "").replace(/\/+$/, "")
    const name = panel.mozString(drop, "application/x-moz-file-promise-dest-filename") ||
      PercentCode.decode(base.slice(base.lastIndexOf("/") + 1)) || "image"
    return panel.isInline(url) ? name.replace(/\.[^.]*$/, "") + ".png" : name
  }

  function inlineImage(drop, url) {
    const pixels = panel.isImage(drop) && panel.isInline(url) ?
      drop.getDataAsArrayBuffer("image/png") : null
    return pixels && pixels.byteLength > 0 ? pixels : null
  }

  function dropUrls(drop) {
    const imageUrl = panel.isImage(drop) ?
      panel.mozString(drop, "application/x-moz-file-promise-url") : ""
    return imageUrl ? [imageUrl] : drop.urls.map(String)
  }

  function dropOn(key, urls, imageName, imageData, linkTarget) {
    const device = ConnectedDevices.find(key)
    const driver = Drivers.driverFor(device)
    return !!driver && !!driver.drop && driver.drop(device, urls, imageName, imageData, linkTarget)
  }

  function testDevicesState() {
    return {
      rows: ConnectedDevices.devices.map(d => {
        const driver = Drivers.driverFor(d)
        return {
          key: d.key,
          name: d.name,
          type: d.type,
          battery: d.battery,
          actions: driver ? driver.actions(d) : [],
          status: driver ? driver.status(d) : "",
          shownStatus: DeviceMessages.shown(d.key, driver ? driver.status(d) : ""),
          notice: driver && driver.notice ?
            DeviceMessages.shown(d.key + "\nnotice", driver.notice(d)) : "",
          detail: driver && driver.detail ? driver.detail(d) : "",
          transfer: driver && driver.transfer ? driver.transfer(d) : null
        }
      }),
      lowBattery: ConnectedDevices.lowBattery,
      editing: panel.activeEditor !== null,
      dropActive: panel.dropActive,
      dropKey: panel.dropKey,
      dropZone: panel.dropZone
    }
  }
}
