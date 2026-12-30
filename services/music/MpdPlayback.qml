import QtQuick

QtObject {
  id: root

  property var host

  readonly property bool fading: fadeTimer.running || restoreTimer.running

  function toggle(screen) {
    if (!root.host.connected) {
      return
    }
    if (fadeTimer.running) {
      fadeTimer.stop()
      root.host.fadeDone = null
      root.host.restoreVolume = -1
      root.host.setVolume(root.host.fadeAnchor)
      return
    }
    if (root.host.state === "play") {
      root.host.fadeOutPause()
    } else {
      root.host.armMerge(screen)
      root.host.fadeInPlay()
    }
  }

  function pauseNow() {
    root.host.send("pause 1")
    root.host.syncPlayer()
  }

  function fadeOutPause() {
    if (!root.host.streamAudio) {
      root.host.pauseNow()
      return
    }
    const from = root.host.volume >= 0 ? root.host.volume : root.host.displayVolume
    if (from <= 0) {
      root.host.pauseNow()
      return
    }
    root.host.restoreVolume = from
    root.host.startFade(from, 0, () => {
      root.host.send("pause 1")
      restoreTimer.restart()
    })
  }

  function fadeInPlay() {
    const target = root.host.restoreVolume > 0
      ? root.host.restoreVolume
      : (root.host.lastVolume > 0
        ? root.host.lastVolume
        : Math.max(0, root.host.displayVolume))
    root.host.send("play")
    root.host.syncPlayer()
    if (root.host.streamAudio && target > 0) {
      root.host.restoreVolume = -1
      root.host.startFade(0, target, null)
    } else if (target > 0) {
      root.host.restoreVolume = target
    } else {
      root.host.restoreVolume = -1
    }
  }

  function playUnannounced() {
    root.host.unannouncedAt = Date.now()
    root.host.send("play")
    root.host.syncPlayer()
  }

  function startFade(from, to, done) {
    root.host.fadeFrom = from
    root.host.fadeTo = to
    root.host.fadeAnchor = Math.max(from, to)
    root.host.fadeStart = Date.now()
    root.host.fadeDone = done
    root.host.setVolume(from)
    fadeTimer.restart()
  }

  function next(screen) {
    if (!root.host.connected) {
      return
    }
    if (root.host.state === "play") {
      root.host.armMerge(screen)
    }
    root.host.send("next")
    root.host.syncPlayer()
  }

  function prev(screen) {
    if (!root.host.connected) {
      return
    }
    if (root.host.state === "play") {
      root.host.armMerge(screen)
    }
    root.host.send("previous")
    root.host.syncPlayer()
  }

  function seek(seconds) {
    if (!root.host.connected) {
      return
    }
    const target = Math.max(0, Math.round(seconds))
    root.host.setElapsed(target)
    root.host.send("seekcur " + target)
    root.host.syncStatus()
  }

  function setVolume(v) {
    if (!root.host.streamAudio) {
      return
    }
    root.host.streamAudio.volume = Math.max(0, Math.min(100, Math.round(v))) / 100
  }

  function setRepeatCycle() {
    if (!root.host.connected) {
      return
    }
    if (!root.host.repeat) {
      root.host.send("repeat 1")
      root.host.send("single 0")
    } else if (!root.host.single) {
      root.host.send("repeat 1")
      root.host.send("single 1")
    } else {
      root.host.send("repeat 0")
      root.host.send("single 0")
    }
    root.host.syncStatus()
  }

  function setRandomWeighted(on) {
    root.host.weightedRandom = on
    root.host.saveState()
    if (!on) {
      return
    }
    root.host.send("random 0", null)
    root.host.reorderRemaining(root.host.song)
  }

  function onStreamAudioChanged() {
    if (root.host.streamAudio) {
      root.host.streamSince = Date.now()
      volumeSettleTimer.restart()
      if (root.host.restoreVolume > 0) {
        root.host.setVolume(root.host.restoreVolume)
        root.host.restoreVolume = -1
      }
    }
  }

  property Timer fadeTimer: Timer {
    id: fadeTimerObj


    interval: 30
    repeat: true
    onTriggered: {
      const t = Math.min(1, (Date.now() - root.host.fadeStart) / root.host.fadeDuration)
      const e = t * t * (3 - 2 * t)
      root.host.setVolume(root.host.fadeFrom + (root.host.fadeTo - root.host.fadeFrom) * e)
      if (t >= 1) {
        fadeTimerObj.stop()
        const cb = root.host.fadeDone
        root.host.fadeDone = null
        if (cb) {
          cb()
        }
      }
    }
  }

  property Timer restoreTimer: Timer {

    interval: 150
    repeat: false
    onTriggered: {
      if (root.host.restoreVolume < 0 || !root.host.streamAudio) {
        return
      }
      root.host.setVolume(root.host.restoreVolume)
      root.host.restoreVolume = -1
    }
  }

  property Timer volumeSettleTimer: Timer {

    interval: 400
    repeat: false
    onTriggered: {
      if (root.host.streamAudio) {
        root.host.lastVolume = Math.min(100, Math.round(root.host.streamAudio.volume * 100))
      }
    }
  }
}
