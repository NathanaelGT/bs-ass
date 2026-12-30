import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import ".."
import "../PercentCode.js" as PercentCode
import "../../bar/widgets"

QtObject {
  id: root

  property var host: null
  property Timer avatarCaptureTimer: Timer {
    id: avatarCaptureTimer

    interval: 3000
    running: false
    onTriggered: {
      if (root.host.avatarJob !== null) {
        root.host.finishAvatarCapture(root.host.avatarJob, "")
      }
    }
  }

  function snapshotFor(n, ts) {
    return {
      ts: ts,
      appName: n.appName,
      appIcon: n.appIcon,
      desktopEntry: n.desktopEntry,
      summary: n.summary,
      body: n.body,
      urgency: n.urgency,
      actions: n.actions.map(a => a.text),
      transient: n.transient,
      avatarKey: host.avatarKeyOf(n),
      image: String(n.image || "")
    }
  }

  function stageImage(record) {
    const img = host.localImagePath(record.snap.image)
    if (img === "") {
      return
    }
    if (record.imageTmp === "") {
      host.imageSeq += 1
      record.imageTmp = host.imageTmpDir + "/" + host.imageSeq + ".img"
    }
    NotifStore.stageImage(img, record.imageTmp)
  }

  function refreshSnapshot(record) {
    record.updatePending = false
    const prev = record.snap
    const snap = host.snapshotFor(record.n, record.snap.ts)
    if (record.imageTmp !== "" && snap.image !== prev.image) {
      NotifStore.run(["rm", "-f", record.imageTmp])
      record.imageTmp = ""
    }
    record.snap = snap
    host.stageImage(record)
    if (snap.avatarKey !== "" && (snap.avatarKey !== prev.avatarKey || snap.image !== prev.image)) {
      host.requestAvatarCapture(record)
    }
    host.bannerRevision += 1
  }

  function updateRecord(record) {
    if (!record.updatePending) {
      return
    }
    const n = record.n
    const wasCritical = record.snap.urgency === NotificationUrgency.Critical
    host.refreshSnapshot(record)
    record.remaining = host.timeoutFor(n)
    record.sticky = host.stickyOf(n)
    host.reconcileBanner()
    if (!wasCritical && n.urgency === NotificationUrgency.Critical && host.shouldToast(n)) {
      host.playChime(n)
      host.presentArrival(record)
    }
  }

  function localImagePath(src) {
    let p = src === undefined || src === null ? "" : String(src)
    if (p.indexOf("image://icon/") === 0) {
      p = p.substring(13)
    } else if (p.indexOf("file://") === 0) {
      p = PercentCode.decode(p.substring(7))
    }
    if (p.indexOf("/") !== 0) {
      return ""
    }
    return p
  }

  function avatarKeyOf(n) {
    if (!n || !String(n.image || "").startsWith("image://qsimage/")) {
      return ""
    }
    if (!n.appName || !n.summary) {
      return ""
    }
    return n.appName + "\u001f" + n.summary
  }

  function requestAvatarCapture(record) {
    const key = host.avatarKeyOf(record.n)
    const source = String(record.n.image || "")
    if (key === "" || source === "") {
      return
    }
    if (record.avatarSource === source && record.avatarKey === key) {
      return
    }
    if (record.avatarPendingSource === source && record.avatarPendingKey === key) {
      return
    }
    record.avatarPendingSource = source
    record.avatarPendingKey = key
    const gen = (host.avatarCaptureGen[key] || 0) + 1
    const gens = Object.assign({}, host.avatarCaptureGen)
    gens[key] = gen
    host.avatarCaptureGen = gens
    host.avatarQueue = host.avatarQueue.filter(job => job.key !== key).concat([
      {
        key: key,
        source: source,
        gen: gen,
        stamp: Date.now(),
        record: record
      }
    ])
    host.pumpAvatarCapture()
  }

  function pumpAvatarCapture() {
    if (host.avatarCaptureBusy || host.avatarQueue.length === 0) {
      return
    }
    const queue = host.avatarQueue.slice()
    const job = queue.shift()
    host.avatarQueue = queue
    host.avatarJob = job
    host.avatarCaptureBusy = true
    host.avatarCaptureSource = job.source
    host.avatarCaptureRequest += 1
    avatarCaptureTimer.restart()
  }

  function avatarCaptureReady(id, item) {
    const job = host.avatarJob
    if (!job || id !== host.avatarCaptureRequest || job.grabbed === true) {
      return
    }
    if (String(item.source) !== job.source) {
      return
    }
    job.grabbed = true
    avatarCaptureTimer.stop()
    item.grabToImage(result => {
      if (!result) {
        host.finishAvatarCapture(job, "")
        return
      }
      host.imageSeq += 1
      const path = host.imageTmpDir + "/avatar-" + host.imageSeq + ".png"
      if (!result.saveToFile(path)) {
        host.finishAvatarCapture(job, "")
        return
      }
      host.finishAvatarCapture(job, path)
    })
  }

  function avatarCaptureFailed(id) {
    const job = host.avatarJob
    if (!job || id !== host.avatarCaptureRequest) {
      return
    }
    host.finishAvatarCapture(job, "")
  }

  function finishAvatarCapture(job, path) {
    if (host.avatarJob !== job) {
      if (path !== "") {
        Quickshell.execDetached(["rm", "-f", path])
      }
      return
    }
    avatarCaptureTimer.stop()
    host.avatarJob = null
    host.avatarCaptureBusy = false
    host.avatarCaptureSource = ""
    const record = job.record
    if (path !== "") {
      const latest = host.avatarCaptureGen[job.key] === job.gen
      const discard = record && (record.discard === true || record.snap.transient === true)
      if (!latest || discard) {
        Quickshell.execDetached(["rm", "-f", path])
      } else {
        if (record) {
          record.avatarKey = job.key
          record.avatarSource = job.source
          record.avatarPendingSource = ""
          record.avatarPendingKey = ""
        }
        NotifStore.saveAvatar(job.key, path, job.stamp)
      }
    } else if (record && record.avatarPendingSource === job.source
        && record.avatarPendingKey === job.key) {
      record.avatarPendingSource = ""
      record.avatarPendingKey = ""
    }
    host.pumpAvatarCapture()
  }
}
