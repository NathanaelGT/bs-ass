import QtQuick
import Quickshell.Io
import "../../services"

Repeater {
  id: root

  property var launcher: null

  model: Providers.providers

  delegate: Item {
    id: providerProcItem

    required property var modelData

    width: 0
    height: 0

    Component.onCompleted: root.launcher.registerProviderProc(
      providerProcItem.modelData.key, providerProc)

    Process {
      id: providerProc

      running: false
      stdout: StdioCollector {
        onStreamFinished: root.launcher.handleProviderOutput(
          providerProcItem.modelData.key, text)
      }
      onExited: code => root.launcher.handleProviderExit(
        providerProcItem.modelData.key, code)
    }
  }
}
