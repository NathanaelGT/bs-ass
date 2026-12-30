pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "MpdFormat.js" as Format

Singleton {
  id: root

  signal titleArrival(string screen)

  property string pendingTag: ""

  property real pendingTagAt: 0

  property real unannouncedAt: 0

  property string host: Quickshell.env("MPD_HOST") || "127.0.0.1"
  property int port: {
    const p = parseInt(Quickshell.env("MPD_PORT"))
    return isNaN(p) ? 6600 : p
  }
  property string socketPath: {
    if (root.host.indexOf("/") >= 0) {
      return root.host
    }
    return (Quickshell.env("XDG_DATA_HOME")
      || Quickshell.env("HOME") + "/.local/share") + "/mpd/socket"
  }

  property string musicDir: ""
  property string stateFile: (Quickshell.env("XDG_STATE_HOME")
    || Quickshell.env("HOME") + "/.local/state") + "/quickshell/music/state.json"
  property string cacheDir: (Quickshell.env("XDG_CACHE_HOME")
    || Quickshell.env("HOME") + "/.cache") + "/quickshell/music"

  property bool greeted: false
  property string version: ""
  property string state: "stop"
  property var song: null
  property real elapsed: 0
  property bool repeat: false
  property int bitrate: 0
  property string audioFormat: ""
  property bool random: false
  property bool single: false
  property var queue: []
  property int artIndex: 0
  property bool coverRestartPending: false
  property bool idleInFlight: false
  property var awaiting: null
  property var sendQueue: []
  property bool clearingQueue: false
  property int clearSeq: 0
  property bool localQueuePending: false
  property bool localOrderApplied: false

  property var favorites: ({})
  property var pinned: ({})
  property int stickerSeq: 0
  property string playSource: ""
  property bool weightedRandom: false
  property int lastTab: 0
  property string coverPath: ""
  property var trackCovers: ({})
  property var trackCoverQueue: []

  property var folders: ({})
  property var counts: ({})
  property var songsByUri: ({})
  property bool allSongsLoaded: false

  readonly property bool connected: greeted
  readonly property real duration: song ? song.duration : 0
  readonly property string streamName: "mpd.music"
  readonly property var streamNode: {
    const nodes = Pipewire.nodes ? Pipewire.nodes.values : []
    for (let i = 0; i < nodes.length; i++) {
      if (nodes[i].name === root.streamName) {
        return nodes[i]
      }
    }
    return null
  }
  readonly property var streamAudio: root.streamNode ? root.streamNode.audio : null
  readonly property int volume: root.streamAudio
    ? Math.min(100, Math.round(root.streamAudio.volume * 100))
    : -1
  property int lastVolume: 0
  property real streamSince: 0
  property real songChangedAt: 0
  property real elapsedBase: 0
  property real elapsedAt: 0

  function setElapsed(seconds) {
    root.elapsedBase = seconds
    root.elapsedAt = Date.now()
    root.elapsed = seconds
  }
  onStreamAudioChanged: playbackHelper.onStreamAudioChanged()
  onVolumeChanged: {
    if (root.fading) {
      return
    }
    if (root.volume > 0 || (root.volume >= 0 && Date.now() - root.streamSince > 300)) {
      root.lastVolume = root.volume
    }
  }
  readonly property bool fading: playbackHelper.fading
  property real fadeFrom: 0
  property real fadeTo: 0
  property real fadeAnchor: 0
  property real fadeStart: 0
  property int fadeDuration: 500
  property var fadeDone: null
  property real restoreVolume: -1
  readonly property int displayVolume: root.fading
    ? Math.max(0, Math.round(root.fadeAnchor))
    : (root.volume > 0 || (root.volume >= 0 && Date.now() - root.streamSince > 300)
      ? root.volume
      : Math.max(0, root.lastVolume))
  readonly property bool streamStable: root.streamNode !== null || streamGraceTimer.running
  onStreamNodeChanged: {
    if (!root.streamNode) {
      streamGraceTimer.restart()
    }
  }
  readonly property var coverNames: [
    "cover.jpg", "cover.png", "folder.jpg", "folder.png",
    "front.jpg", "front.png", "album.jpg", "album.png"
  ]
  readonly property string artUrl: root.coverPath.length > 0 ? ("file://" + root.coverPath) : ""

  function shellQuote(s) { return Format.shellQuote(s) }
  function esc(s) { return Format.esc(s) }
  function baseName(file) { return Format.baseName(file) }
  function parentDir(file) { return Format.parentDir(file) }
  function parseFileTags(file) { return Format.parseFileTags(file) }
  function toNum(value) { return Format.toNum(value) }
  function toInt(value, fallback) { return Format.toInt(value, fallback) }
  function parsePairs(lines) { return Format.parsePairs(lines) }
  function parseSongs(lines) { return Format.parseSongs(lines) }
  function parseLsInfo(lines) { return Format.parseLsInfo(lines) }
  function parseCount(lines) { return Format.parseCount(lines) }
  function parseStickerFind(lines) { return Format.parseStickerFind(lines) }
  function fmtTime(seconds) { return Format.fmtTime(seconds) }
  function fmtCount(value) { return Format.fmtCount(value) }
  function reset() { return coreHelper.reset() }
  function write(text) { return coreHelper.write(text) }
  function onLine(line) { return coreHelper.onLine(line) }
  function send(command, callback, onError) { return coreHelper.send(command, callback, onError) }
  function pump() { return coreHelper.pump() }
  function onIdle(lines) { return coreHelper.onIdle(lines) }
  function bootstrap() { return coreHelper.bootstrap() }
  function applyConfig(pairs) { return coreHelper.applyConfig(pairs) }
  function applyStatus(pairs, force) { return coreHelper.applyStatus(pairs, force) }
  function applySong(obj) { return coreHelper.applySong(obj) }
  function applyQueue(lines) { return coreHelper.applyQueue(lines) }
  function fetchStatus(force) { return coreHelper.fetchStatus(force) }
  function syncStatus() { return coreHelper.syncStatus() }
  function syncPlayer() { return coreHelper.syncPlayer() }
  function syncAll() { return coreHelper.syncAll() }
  function refresh() { return coreHelper.refresh() }
  function updateDb() { return coreHelper.updateDb() }
  function seedLibrary() { return coreHelper.seedLibrary() }
  function armMerge(screen) { return coreHelper.armMerge(screen) }
  function noteTitleEvent() { return coreHelper.noteTitleEvent() }
  function attemptConnect() { return coreHelper.attemptConnect() }
  function toggle(screen) { return playbackHelper.toggle(screen) }
  function pauseNow() { return playbackHelper.pauseNow() }
  function fadeOutPause() { return playbackHelper.fadeOutPause() }
  function fadeInPlay() { return playbackHelper.fadeInPlay() }
  function playUnannounced() { return playbackHelper.playUnannounced() }
  function startFade(from, to, done) { return playbackHelper.startFade(from, to, done) }
  function next(screen) { return playbackHelper.next(screen) }
  function prev(screen) { return playbackHelper.prev(screen) }
  function seek(seconds) { return playbackHelper.seek(seconds) }
  function setVolume(v) { return playbackHelper.setVolume(v) }
  function setRepeatCycle() { return playbackHelper.setRepeatCycle() }
  function setRandomWeighted(on) { return playbackHelper.setRandomWeighted(on) }
  function playFolder(dir, screen) { return queueHelper.playFolder(dir, screen) }
  function playTracks(uris, source, startUri, screen) {
    return queueHelper.playTracks(uris, source, startUri, screen)
  }
  function playQueuedUri(uri) { return queueHelper.playQueuedUri(uri) }
  function playPinned(startUri, screen) { return queueHelper.playPinned(startUri, screen) }
  function playFavorites(startUri, screen) { return queueHelper.playFavorites(startUri, screen) }
  function playAll(screen) { return queueHelper.playAll(screen) }
  function playFolderTrack(folder, uri, screen) {
    return queueHelper.playFolderTrack(folder, uri, screen)
  }
  function addTrack(uri) { return queueHelper.addTrack(uri) }
  function playQueueId(id, screen) { return queueHelper.playQueueId(id, screen) }
  function deleteQueueId(id) { return queueHelper.deleteQueueId(id) }
  function moveQueueId(id, target) { return queueHelper.moveQueueId(id, target) }
  function clearQueue() { return queueHelper.clearQueue() }
  function beginClear() { return queueHelper.beginClear() }
  function handleQueueEnd() { return queueHelper.handleQueueEnd() }
  function extendQueueRandom() { return queueHelper.extendQueueRandom() }
  function inPlaySource(file) { return queueHelper.inPlaySource(file) }
  function weightedKey(w) { return queueHelper.weightedKey(w) }
  function weightOf(uri) { return queueHelper.weightOf(uri) }
  function reorderRemaining(currentSong) { return queueHelper.reorderRemaining(currentSong) }
  function applyLocalOrder(ordered) { return queueHelper.applyLocalOrder(ordered) }
  function clearAndPlayWeighted(dir) { return queueHelper.clearAndPlayWeighted(dir) }
  function lsdir(dir, cb) { return libraryHelper.lsdir(dir, cb) }
  function fetchCount(dir, cb) { return libraryHelper.fetchCount(dir, cb) }
  function loadAllSongs(cb) { return libraryHelper.loadAllSongs(cb) }
  function collectionEntries(set) { return libraryHelper.collectionEntries(set) }
  function searchSubtree(dir, query, cb) { return libraryHelper.searchSubtree(dir, query, cb) }
  function refreshStickers() { return libraryHelper.refreshStickers() }
  function setFavorite(uri, on) { return libraryHelper.setFavorite(uri, on) }
  function setPinned(uri, on) { return libraryHelper.setPinned(uri, on) }
  function isFavorite(uri) { return libraryHelper.isFavorite(uri) }
  function isPinned(uri) { return libraryHelper.isPinned(uri) }
  function resolveCover() { return libraryHelper.resolveCover() }
  function trackCover(file) { return libraryHelper.trackCover(file) }
  function ensureTrackCover(file) { return libraryHelper.ensureTrackCover(file) }
  function pumpTrackCover() { return libraryHelper.pumpTrackCover() }
  function loadState() { return storageHelper.loadState() }
  function saveState() { return storageHelper.saveState() }
  function doSaveState() { return storageHelper.doSaveState() }

  property bool sockActive: false

  Loader {
    id: sockLoader

    active: root.sockActive
    sourceComponent: Socket {
      connected: true
      path: root.socketPath
      parser: SplitParser {
        splitMarker: "\n"
        onRead: line => root.onLine(line)
      }

      onConnectionStateChanged: if (!connected) {
        root.reset()
      }

      onError: error => {
        console.warn("mpd socket error:" + error)
      }
    }
  }

  Timer {
    id: streamGraceTimer

    interval: 1000
    repeat: false
  }

  PwObjectTracker {
    objects: root.streamNode ? [root.streamNode] : []
  }

  MpdCore {
    id: coreHelper
    host: root
    sock: sockLoader
  }

  MpdPlayback {
    id: playbackHelper
    host: root
  }

  MpdQueue {
    id: queueHelper
    host: root
  }

  MpdLibrary {
    id: libraryHelper
    host: root
  }

  MpdStorage {
    id: storageHelper
    host: root
  }
}
