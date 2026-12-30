import QtQuick
import "../../services"

Item {
  id: root

  required property var panel
  required property var geom
  required property var behavior
  required property var keyCatcherWindow

  Connections {
    target: Panels

    function onMorphStateChanged() {
      panel.neckFrom = geom.neck
      panel.morphHandoffFrames = 0
      panel.morphingIn = false
      panel.morphOutFrom = geom.contentOpacity
      panel.morphFreeze = (
        panel.morphOwning && Panels.morphState.from === panel.panelName ? {
          x: geom.morphX,
          y: geom.morphY,
          width: geom.morphW,
          height: geom.morphH,
          concave: geom.cardRect.concave
        } : null
      )
      behavior.stopMorph()
    }

    function onMorphTChanged() {
      if (panel.morphingOut && Panels.morphT >= 1) {
        behavior.stopMorph()
      }
    }

    function onMorphFromChanged() {
      behavior.tryStartMorphIn()
    }

    function onBarReadyStateChanged(screen, ready) {
      if (screen === panel.screenId && ready) {
        behavior.tryUnlockSlide()
      }
    }
  }

  Connections {
    target: panel.host

    function onVisibleChanged() {
      if (panel.host.visible) {
        panel.surfaceUnmapped = true
      }
    }
  }

  Connections {
    target: keyCatcherWindow
    enabled: panel.surfaceUnmapped

    function onFrameSwapped() {
      panel.surfaceUnmapped = false
    }
  }

  Connections {
    target: keyCatcherWindow
    enabled: panel.morphHandoffFrames > 0

    function onFrameSwapped() {
      panel.morphHandoffFrames = panel.morphHandoffFrames - 1
      if (panel.morphHandoffFrames === 0) {
        Panels.morphReleased = true
      }
    }
  }

  Connections {
    target: Hypr

    function onActiveWindowAddressChanged() {
      if (!panel.open || !panel.dismissOnBackdrop || panel.dragActive) {
        return
      }
      if (Hypr.activeWindowAddress === panel.windowAtOpen) {
        return
      }
      Panels.close()
    }

    function onFocusedWorkspaceNameChanged() {
      if (!panel.open || !panel.dismissOnBackdrop || panel.dragActive) {
        panel.dragClosePending = (
          panel.open && panel.dismissOnBackdrop && panel.dragActive
          && Hypr.focusedWorkspaceName !== panel.workspaceAtOpen
        )
        return
      }
      if (Hypr.focusedWorkspaceName === panel.workspaceAtOpen) {
        panel.dragClosePending = false
        return
      }
      Panels.close()
    }
  }
}
