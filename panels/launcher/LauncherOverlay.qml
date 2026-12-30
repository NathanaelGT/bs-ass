import QtQuick
import "../../theme"
import "../../components"
import "../../services"

ParamDropdown {
  id: root

  property var launcher: null

  width: launcher.customViewActive && launcher.activeChip
    ? Math.max(Theme.dropdownWidth, launcher.activeChip.width) : Theme.dropdownWidth
  candidates: launcher.paramCandidates
  currentIndex: launcher.paramCandidateIndex
  currentValue: launcher.paramValueOf(launcher.focusTarget)
  codeWidth: Providers.codeWidthOf(launcher.findParam(launcher.focusTarget))
  visible: launcher.dropdownOpen && launcher.activeChip !== null
  onActivated: index => {
    const item = launcher.paramCandidates[index]
    if (item) {
      launcher.onParamPicked(launcher.focusTarget, Providers.valueOf(item))
      if (launcher.viewOwnsInput) {
        launcher.focusTerm()
      }
    }
  }
}
