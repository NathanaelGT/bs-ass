pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  property var jobs: ({})
  property var client: null
  readonly property string socketPath: Quickshell.env("XDG_RUNTIME_DIR") +
    "/quickshell-transfers.sock"
  readonly property bool listening: socketServer.active

  signal failed(var job)
  signal succeeded(var job, real elapsedMs)

  function matches(job, name) {
    if (job.app !== "org.kde.kdeconnect.daemon") {
      return false
    }
    return [job.title, job.descriptionValue1, job.descriptionValue2].some(
      text => String(text || "").indexOf(name) >= 0
    )
  }

  function jobFor(name) {
    return Object.values(root.jobs).find(job => root.matches(job, name)) || null
  }

  function cancel(job) {
    const next = Object.assign({}, root.jobs)
    next[job.id] = Object.assign({}, job, {
      cancelling: true
    })
    root.jobs = next
    if (root.client) {
      root.client.write("cancel " + job.id + "\n")
      root.client.flush()
    }
  }

  function readLine(line) {
    let event
    try {
      event = JSON.parse(line)
    } catch (e) {
      console.warn("Transfers: unreadable job event", line)
      return
    }
    const next = Object.assign({}, root.jobs)
    const job = Object.assign({
      id: event.id,
      app: event.app,
      startedAt: Date.now()
    }, next[event.id] || {}, event.data || {})
    if (event.event === "end") {
      delete next[event.id]
      if (event.errorCode !== 0 && !job.cancelling) {
        console.warn(
          "Transfers: job failed", event.app, job.title, event.errorCode, event.errorMessage
        )
        root.failed(job)
      } else if (event.errorCode === 0) {
        root.succeeded(job, Date.now() - job.startedAt)
      }
    } else {
      next[event.id] = job
    }
    root.jobs = next
  }

  SocketServer {
    id: socketServer

    active: true
    path: root.socketPath
    handler: Component {
      Socket {
        id: clientSocket

        parser: SplitParser {
          splitMarker: "\n"
          onRead: line => root.readLine(line)
        }
        onConnectedChanged: {
          if (clientSocket.connected) {
            root.client = clientSocket
          } else if (root.client === clientSocket) {
            root.client = null
            root.jobs = {}
          }
        }
      }
    }
  }
}
