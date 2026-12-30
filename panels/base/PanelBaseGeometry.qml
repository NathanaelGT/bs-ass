import QtQuick
import "../../theme"
import "../../services"

QtObject {
  id: root

  required property var panel

  readonly property int morphDuration: Math.round(200 * Panels.animSlowdown)
  readonly property real morphFadeEnd: 0.7
  readonly property bool cardDeployed: (
    panel.open && (panel.slideUnlocked || panel.morphingIn || panel.morphOwning)
    || panel.morphingOut
  )
  readonly property bool growMode: (
    panel.attached && panel.stemEnabled && panel.contentBorderColor.a > 0
  )
  readonly property bool trayStemSwitching: (
    panel.panelName === "tray" && Panels.traySwitching && panel.stemEnabled
    && panel.stemPill !== null && root.cardDeployed
  )
  readonly property real trayStemNeck: {
    if (!root.trayStemSwitching) {
      return 1
    }
    const t = Panels.traySwitchT
    const close = Panels.traySwitchClose
    if (t < close) {
      return 1 - panel.smoothstep(t / close)
    }
    return panel.easeOut((t - close) / (1 - close))
  }
  readonly property real growTarget: root.growMode && root.cardDeployed ? 1 : 0
  readonly property bool growAnimates: (
    !panel.morphingIn && !panel.morphingOut && !panel.morphOwning && !panel.morphedAway
  )
  readonly property int growLeadMs: 16
  readonly property real growReferenceSize: 1400
  readonly property int growDuration: Math.round(
    Math.max(
      147,
      Math.min(267, 267 * Math.sqrt(
        Math.hypot(panel.cardWidth, panel.cardHeight) / root.growReferenceSize
      ))
    ) * Panels.animSlowdown
  )
  readonly property real flareSplit: 0.2
  readonly property real growStart: 0.08
  readonly property real flareT: (
    root.growMode
      ? Math.min(panel.stemProgress, panel.smoothstep(panel.growT / root.flareSplit))
      : panel.stemProgress
  )
  readonly property real growP: (
    1 - Math.pow(
      1 - panel.clamp01((panel.growT - root.growStart) / (1 - root.growStart)), 3
    )
  )
  readonly property real drainT: Math.pow(panel.growT / 0.4, 1.5)
  readonly property real liquidTop: (
    panel.stemPill
      ? panel.stemPill.y + (panel.dockY + Theme.barThickness - panel.stemPill.y)
        * root.drainT : 0
  )
  readonly property real liquidBottom: (
    panel.stemPill ? root.liquidTop + panel.stemPill.height : 0
  )
  readonly property real liquidDepth: Math.max(0, root.liquidBottom - panel.dockY)
  readonly property real liquidAlpha: Math.pow(1 - panel.clamp01(panel.growT / 0.6), 2)
  readonly property real liquidFeather: (
    panel.stemPill ? Theme.panelDrainFeather * panel.stemPill.height : 1
  )
  readonly property real liquidKnee: (
    root.liquidTop - (1 - root.liquidAlpha) * root.liquidFeather
  )
  readonly property real pillSquare: panel.smoothstep(panel.growT / 0.2)
  readonly property real dropRadius: (
    panel.stemPill
      ? Math.min(Theme.capsuleRadius, panel.stemPill.height / 2) * (1 - root.pillSquare)
      : 0
  )
  readonly property real neckZip: 0.6
  readonly property real neckCloseSpan: 0.3
  readonly property real neckOpenStart: 0.05
  readonly property string morphPeer: (
    Panels.morphState.screen !== panel.screenId || panel.panelName === "" ? ""
      : Panels.morphState.from === panel.panelName ? Panels.morphState.to
        : Panels.morphState.to === panel.panelName ? Panels.morphState.from : ""
  )
  readonly property bool wellMorph: (
    root.growMode && panel.stemPill !== null
    && (panel.morphingOut || panel.morphingIn || panel.morphOwning)
    && root.morphPeer !== "" && Panels.pillRect(panel.screenId, root.morphPeer) !== null
  )
  readonly property real neckCover: (
    panel.stemPill ? panel.clamp01(
      (Math.min(
        panel.stemPill.x + panel.stemPill.width,
        root.morphX + root.morphW - panel.contentOuterPad
      ) - Math.max(
        panel.stemPill.x, root.morphX + panel.contentOuterPad
      )) / panel.stemPill.width
    ) : 0
  )
  readonly property real neck: (
    root.trayStemSwitching ? root.trayStemNeck
      : (!root.wellMorph
        ? (root.growMode && root.cardDeployed ? 1 : 0)
        : root.neckCover * (
          panel.morphingOut
            ? panel.neckFrom * (1 - panel.smoothstep(Panels.morphT / root.neckCloseSpan))
            : panel.neckFrom + (1 - panel.neckFrom) * panel.easeOut(
              (Panels.morphT - root.neckOpenStart) / (1 - root.neckOpenStart)
            )
        ))
  )
  readonly property real neckZ: panel.clamp01(root.neck / root.neckZip)
  readonly property bool morphWellDrawn: (
    (root.wellMorph || root.trayStemSwitching) && !panel.topDocked
    && (panel.morphOwning || panel.morphingOut && !Panels.morphReleased
      || root.trayStemSwitching)
  )
  readonly property var pillDrainState: (
    root.growMode && panel.panelName !== "" && panel.stemPill ? (
      root.wellMorph || root.trayStemSwitching ? ({
        level: 0.001,
        alpha: 1 - root.neck,
        square: root.neckZ,
        flush: root.flushSide(1) ? 1 : root.flushSide(-1) ? -1 : 0
      }) : ({
        level: (root.liquidTop - panel.stemPill.y) / panel.stemPill.height,
        alpha: root.liquidAlpha,
        square: panel.clamp01((root.liquidTop - panel.stemPill.y) / 2),
        flush: root.flushSide(1) ? 1 : root.flushSide(-1) ? -1 : 0
      })
    ) : null
  )
  readonly property bool growActive: (
    root.growMode && panel.growT < 1 && !panel.morphingIn && !panel.morphOwning
    && !panel.morphingOut
  )
  readonly property real stemFlare: Theme.barThickness / 2
  readonly property real growRoom: (
    Math.min(root.stemFlare + Theme.rowRadius, root.liquidDepth)
  )
  readonly property real growRoomLeft: root.flushSide(-1) ? 0 : root.growRoom
  readonly property real growRoomRight: root.flushSide(1) ? 0 : root.growRoom
  readonly property real growX: panel.lerp(
    panel.stemX - panel.contentOuterPad - root.growRoomLeft, panel.cardX, root.growP
  )
  readonly property real growW: panel.lerp(
    panel.stemWidth + panel.contentOuterPad * 2 + root.growRoomLeft + root.growRoomRight,
    panel.cardWidth,
    root.growP
  )
  readonly property real growInsetX: (
    (panel.contentOuterPad - Math.min(root.liquidDepth, panel.contentOuterPad))
    * (1 - root.growP)
  )
  readonly property real liquidReach: (
    root.liquidDepth + Math.min(root.liquidDepth, panel.contentOuterPad)
  )
  readonly property real growH: Math.max(
    panel.cardHeight * root.growP, Math.min(panel.cardHeight, root.liquidReach)
  )
  readonly property real growShift: root.growActive ? root.growH - panel.cardHeight : 0
  readonly property real wellLeft: (
    (root.growActive ? root.growX - panel.cardX : 0) + panel.contentOuterPad
  )
  readonly property real wellRight: (
    (root.growActive ? root.growX + root.growW - panel.cardX : panel.cardWidth)
    - panel.contentOuterPad
  )
  readonly property real wellBottom: (
    (root.growActive ? root.growH : panel.cardHeight) - panel.contentOuterPad
  )
  readonly property real connectionBottom: (
    root.wellBottom > 0 ? panel.dockY + root.wellBottom
      : panel.stemPill
        ? Math.max(panel.stemPill.y + panel.stemPill.height, root.liquidBottom) : 0
  )
  readonly property real connectionBottomCorner: (
    Math.max(root.dropRadius, Theme.rowRadius)
  )
  readonly property bool morphActive: (
    panel.morphingOut || panel.morphOwning || root.growActive
  )
  readonly property real barEdgeInset: (
    panel.screenId === "eDP-1" ? 0 : Theme.barMargin
  )
  readonly property bool barJoinable: (
    panel.attached && panel.concave && panel.shown && !panel.topDocked
    && !panel.morphingIn
  )
  readonly property real barGapLeft: (
    root.barJoinable
      ? Math.max(0, (root.morphActive ? root.morphX : panel.cardX) - root.barEdgeInset)
      : Infinity
  )
  readonly property real barGapRight: (
    root.barJoinable ? Math.max(
      0,
      panel.width - root.barEdgeInset
        - (root.morphActive ? root.morphX + root.morphW : panel.cardX + panel.cardWidth)
    ) : Infinity
  )
  readonly property real contentRise: (
    root.growActive && panel.stemPill ? panel.shadowPad : 0
  )
  readonly property bool surfaceShown: (
    !root.growActive && !panel.morphingIn && !panel.morphOwning
    && !(panel.morphingOut && (panel.morphOutCard || Panels.morphReleased))
  )
  readonly property var cardRect: ({
    x: panel.cardX,
    y: panel.attached ? panel.dockY : panel.restingY,
    width: panel.cardWidth,
    height: panel.cardHeight,
    concave: panel.attached && panel.concave
  })
  readonly property var morphFromRect: (
    root.trayStemSwitching ? root.cardRect : (Panels.morphFrom || root.cardRect)
  )
  readonly property var morphToRect: (
    root.trayStemSwitching ? root.cardRect : (Panels.morphTo || root.morphFromRect)
  )
  readonly property real morphEase: 1 - Math.pow(1 - Panels.morphT, 3)
  readonly property real morphX: (
    root.growActive
      ? root.growX + root.growInsetX
      : panel.lerp(root.morphFromRect.x, root.morphToRect.x, root.morphEase)
  )
  readonly property real morphY: (
    root.growActive
      ? root.cardRect.y
      : panel.lerp(root.morphFromRect.y, root.morphToRect.y, root.morphEase)
  )
  readonly property real morphW: (
    root.growActive
      ? root.growW - root.growInsetX * 2
      : panel.lerp(root.morphFromRect.width, root.morphToRect.width, root.morphEase)
  )
  readonly property real morphH: (
    root.growActive
      ? root.growH
      : panel.lerp(root.morphFromRect.height, root.morphToRect.height, root.morphEase)
  )
  readonly property real morphFade: panel.smoothstep(Panels.morphT / root.morphFadeEnd)
  readonly property real contentOpacity: (
    panel.morphingIn ? 0
      : panel.morphOwning ? root.morphFade
        : panel.morphingOut ? panel.morphOutFrom * (1 - root.morphFade) : 1
  )

  function flushSide(side) {
    const pill = panel.stemPill
    if (!pill) {
      return false
    }
    const pillEdge = side < 0 ? pill.x : pill.x + pill.width
    const wellEdge = side < 0
      ? panel.cardX + panel.contentOuterPad
      : panel.cardX + panel.cardWidth - panel.contentOuterPad
    return Math.abs(pillEdge - wellEdge) < 1.5
  }

  function pillEdge(side) {
    const pill = panel.stemPill
    return pill ? (side < 0 ? pill.x : pill.x + pill.width) : 0
  }

  function sideAvail(side) {
    return Math.max(
      0,
      side < 0
        ? panel.stemX - panel.cardX - root.wellLeft
        : panel.cardX + root.wellRight - panel.stemX - panel.stemWidth
    )
  }

  function sideFlareReach(side) {
    const avail = root.sideAvail(side)
    return Math.max(
      0, Math.min(root.stemFlare, avail - Math.min(Theme.rowRadius, avail / 2))
    )
  }

  function sideTopCorner(side) {
    if (root.flushSide(side)) {
      return 0
    }
    const fillet = Math.min(root.stemFlare * root.flareT, root.sideFlareReach(side))
    return Math.max(
      0,
      Math.min(Theme.rowRadius, root.sideAvail(side) - fillet, root.wellBottom / 2)
    )
  }

  function sideTopCornerY(side) {
    const corner = root.sideTopCorner(side)
    return root.growActive
      ? Math.max(corner, Math.min(Theme.rowRadius, root.wellBottom / 2)) : corner
  }

  function sideBottomCorner(side) {
    const corner = root.connectionBottomCorner
    return root.flushSide(side) || root.wellBottom <= 0
      ? corner
      : Math.max(
        0, Math.min(corner, root.wellBottom - root.sideTopCornerY(side))
      )
  }

  function sideWellEdge(side) {
    return root.flushSide(side) || root.wellBottom <= 0
      ? root.pillEdge(side)
      : panel.cardX + (side < 0 ? root.wellLeft : root.wellRight)
  }

  function flareCurve(side, inset) {
    const near = root.pillEdge(side)
    const u = root.flareT
    const k = 0.5523
    const flareX = root.sideFlareReach(side) * u
    const flareY = root.stemFlare * u
    return {
      foot: panel.dockY + inset * (2 * u - 1),
      footX: near + side * flareX,
      handleX: near + side * flareX * (1 - k),
      sideX: near - side * inset,
      handleY: panel.dockY - flareY * (1 - k),
      sideY: panel.dockY - flareY
    }
  }

  function liquidStopY(slab, pointY) {
    return Math.max(slab.slabTop, Math.min(slab.slabTop + slab.height, pointY))
  }

  function liquidStop(slab, pointY) {
    return (root.liquidStopY(slab, pointY) - slab.slabTop) / Math.max(1, slab.height)
  }

  function liquidShade(slab, pointY) {
    const drop = panel.stemPill ? panel.stemPill.color : panel.contentColor
    const reach = panel.clamp01(
      (root.liquidStopY(slab, pointY) - root.liquidTop + root.liquidFeather)
      / root.liquidFeather
    )
    return Qt.tint(
      panel.contentColor,
      Qt.rgba(drop.r, drop.g, drop.b, drop.a * Math.min(root.liquidAlpha, reach))
    )
  }

  function svgArc(rx, ry, x, y, sweep) {
    return rx > 0.01 && ry > 0.01
      ? ` A ${rx} ${ry} 0 0 ${sweep} ${x} ${y}` : ` L ${x} ${y}`
  }

  function wellCornerRadius(rightSide) {
    let radius = Theme.rowRadius
    for (const name of [panel.panelName, root.morphPeer]) {
      const drain = Panels.pillDrain(panel.screenId, name)
      if (drain.flush === (rightSide ? 1 : -1)) {
        radius = Math.min(radius, Theme.rowRadius * (1 - drain.square))
      }
    }
    return radius
  }

  function flushWellEdge(rightSide, edge) {
    for (const name of [panel.panelName, root.morphPeer]) {
      const pill = Panels.pillRect(panel.screenId, name)
      const pillEdge = pill ? (rightSide ? pill.x + pill.width : pill.x) : edge
      if (Math.abs(pillEdge - edge) < 1) {
        return pillEdge
      }
    }
    return edge
  }
}
