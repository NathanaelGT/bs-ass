//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import "../theme"
import "../services"
import "../components"
import "../bar"
import "../panels"
import "../osd"
import "../lock"
import "../drivers"
import "../panels/battery"
import "../panels/explorer"
import "../panels/launcher"
import "../panels/music"
import "../panels/network"
import "../panels/notifications"
import "../services/battery"
import "test"

ShellRoot {
  id: root

  property string lastReloadError: ""
  property bool suppressReloadPopup: false

  Component.onCompleted: Quickshell.watchFiles = false

  QtObject {
    property bool engineKeepalive: IdleEngine.running
    property bool phoneSharesKeepalive: PhoneShares.listening
    property bool transfersKeepalive: Transfers.listening
    property string headphoneParkKeepalive: HeadphonePark.trigger
  }

  function workToast(urgency, title, body) {
    Quickshell.execDetached(["notify-send", "-a", "opencode", "-u", urgency, title, body])
  }

  function explorerCall(callback) {
    if (!TestDriver.active) {
      return null
    }
    const panel = TestDriver.panel("explorer")
    if (!panel || !panel.open) {
      return null
    }
    return callback(panel)
  }

  Connections {
    target: Quickshell

    function onReloadFailed(errorString) {
      root.lastReloadError = errorString
      if (root.suppressReloadPopup) {
        Quickshell.inhibitReloadPopup()
      }
    }

    function onReloadCompleted() {
      root.lastReloadError = ""
    }
  }

  IpcHandler {
    target: "notify"

    function send(body: string, urgency: string): void {
      root.workToast(urgency.length > 0 ? urgency : "normal", "Agent", body)
    }
  }

  ShellIpc {
    id: shellIpc
  }

  Connections {
    target: Brightness

    function onUpdated() {
      shellIpc.showBrightness()
    }
  }

  Variants {
    model: [
      {
        name: "launcher",
        description: "Toggle the launcher"
      },
      {
        name: "explorer",
        description: "Toggle the explorer"
      },
      {
        name: "windowSwitcher",
        description: "Cycle the window switcher"
      },
      {
        name: "battery",
        description: "Toggle the battery panel"
      },
      {
        name: "volumeUp",
        description: "Raise the volume"
      },
      {
        name: "volumeDown",
        description: "Lower the volume"
      },
      {
        name: "volumeMute",
        description: "Mute the output"
      },
      {
        name: "micMute",
        description: "Mute the microphone"
      },
      {
        name: "brightnessUp",
        description: "Raise the laptop brightness"
      },
      {
        name: "brightnessDown",
        description: "Lower the laptop brightness"
      },
      {
        name: "extBrightnessUp",
        description: "Raise the external monitor brightness"
      },
      {
        name: "extBrightnessDown",
        description: "Lower the external monitor brightness"
      },
      {
        name: "mediaPlayPause",
        description: "Play or pause media"
      },
      {
        name: "mediaNext",
        description: "Next track"
      },
      {
        name: "mediaPrevious",
        description: "Previous track"
      },
      {
        name: "mediaToggleAll",
        description: "Pause or resume all media"
      }
    ]
    delegate: Component {
      GlobalShortcut {
        required property var modelData

        name: modelData.name
        description: modelData.description
        onPressed: shellIpc[modelData.name]()
      }
    }
  }

  ShellTestIpc {
    host: root
  }

  Variants {
    model: Quickshell.screens
    delegate: Component {
      LockWindow {}
    }
  }

  Variants {
    model: Quickshell.screens
    delegate: Component {
      Bar {}
    }
  }

  Variants {
    model: Quickshell.screens
    delegate: Component {
      BannerWindow {}
    }
  }

  Variants {
    model: Quickshell.screens
    delegate: Component {
      PanelHost {}
    }
  }

  PanelGate {
    id: dashboardGate

    panelKey: "dashboard"
    panelComponent: Component {
      Dashboard {
        modelData: dashboardGate.modelData
      }
    }
  }

  PanelGate {
    id: networkGate

    panelKey: "network"
    panelComponent: Component {
      NetworkPanel {
        modelData: networkGate.modelData
      }
    }
  }

  PanelGate {
    id: bluetoothGate

    panelKey: "bluetooth"
    panelComponent: Component {
      BluetoothPanel {
        modelData: bluetoothGate.modelData
      }
    }
  }

  PanelGate {
    id: devicesGate

    panelKey: "devices"
    panelComponent: Component {
      DevicesPanel {
        modelData: devicesGate.modelData
      }
    }
  }

  PanelGate {
    id: volumeGate

    panelKey: "volume"
    panelComponent: Component {
      VolumePanel {
        modelData: volumeGate.modelData
      }
    }
  }

  PanelGate {
    id: batteryGate

    panelKey: "battery"
    panelComponent: Component {
      BatteryPanel {
        modelData: batteryGate.modelData
      }
    }
  }

  PanelGate {
    id: musicGate

    panelKey: "music"
    panelComponent: Component {
      MusicPanel {
        modelData: musicGate.modelData
      }
    }
  }

  PanelGate {
    id: notificationsGate

    panelKey: "notifications"
    panelComponent: Component {
      NotificationsPanel {
        modelData: notificationsGate.modelData
      }
    }
  }

  PanelGate {
    id: launcherGate

    panelKey: "launcher"
    panelComponent: Component {
      Launcher {
        modelData: launcherGate.modelData
      }
    }
  }

  PanelGate {
    id: powerGate

    panelKey: "power"
    panelComponent: Component {
      PowerMenu {
        modelData: powerGate.modelData
      }
    }
  }

  PanelGate {
    id: windowSwitcherGate

    panelKey: "window-switcher"
    panelComponent: Component {
      WindowSwitcher {
        modelData: windowSwitcherGate.modelData
      }
    }
  }

  PanelGate {
    id: explorerGate

    panelKey: "explorer"
    panelComponent: Component {
      ExplorerPanel {
        modelData: explorerGate.modelData
      }
    }
  }

  PanelGate {
    id: trayGate

    panelKey: "tray"
    panelComponent: Component {
      TrayMenu {
        modelData: trayGate.modelData
      }
    }
  }

  Variants {
    model: Quickshell.screens
    delegate: Component {
      PanelHost {
        id: polkitHost

        shared: false

        PolkitPrompt {
          modelData: polkitHost.modelData
          host: polkitHost
        }
      }
    }
  }

  Variants {
    model: Quickshell.screens
    delegate: Component {
      OsdPopup {}
    }
  }

  Variants {
    model: Quickshell.screens.filter(s => s.name === "eDP-1")
    delegate: Component {
      LockPreview {}
    }
  }
}
