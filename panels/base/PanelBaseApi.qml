import QtQuick

Item {
  id: root

  required property var apiGeom
  required property var apiPaths
  required property var apiBehavior

  readonly property int morphDuration: apiGeom.morphDuration
  readonly property real morphFadeEnd: apiGeom.morphFadeEnd
  readonly property bool cardDeployed: apiGeom.cardDeployed
  readonly property bool growMode: apiGeom.growMode
  readonly property bool trayStemSwitching: apiGeom.trayStemSwitching
  readonly property real trayStemNeck: apiGeom.trayStemNeck
  readonly property bool growAnimates: apiGeom.growAnimates
  readonly property int growLeadMs: apiGeom.growLeadMs
  readonly property real growReferenceSize: apiGeom.growReferenceSize
  readonly property int growDuration: apiGeom.growDuration
  readonly property real flareSplit: apiGeom.flareSplit
  readonly property real growStart: apiGeom.growStart
  readonly property real flareT: apiGeom.flareT
  readonly property real growP: apiGeom.growP
  readonly property real drainT: apiGeom.drainT
  readonly property real liquidTop: apiGeom.liquidTop
  readonly property real liquidBottom: apiGeom.liquidBottom
  readonly property real liquidDepth: apiGeom.liquidDepth
  readonly property real liquidAlpha: apiGeom.liquidAlpha
  readonly property real liquidFeather: apiGeom.liquidFeather
  readonly property real liquidKnee: apiGeom.liquidKnee
  readonly property real pillSquare: apiGeom.pillSquare
  readonly property real dropRadius: apiGeom.dropRadius
  readonly property real neckZip: apiGeom.neckZip
  readonly property real neckCloseSpan: apiGeom.neckCloseSpan
  readonly property real neckOpenStart: apiGeom.neckOpenStart
  readonly property string morphPeer: apiGeom.morphPeer
  readonly property bool wellMorph: apiGeom.wellMorph
  readonly property real neckCover: apiGeom.neckCover
  readonly property real neck: apiGeom.neck
  readonly property real neckZ: apiGeom.neckZ
  readonly property bool morphWellDrawn: apiGeom.morphWellDrawn
  readonly property bool growActive: apiGeom.growActive
  readonly property real stemFlare: apiGeom.stemFlare
  readonly property real growRoom: apiGeom.growRoom
  readonly property real growRoomLeft: apiGeom.growRoomLeft
  readonly property real growRoomRight: apiGeom.growRoomRight
  readonly property real growX: apiGeom.growX
  readonly property real growW: apiGeom.growW
  readonly property real growInsetX: apiGeom.growInsetX
  readonly property real liquidReach: apiGeom.liquidReach
  readonly property real growH: apiGeom.growH
  readonly property real growShift: apiGeom.growShift
  readonly property real wellLeft: apiGeom.wellLeft
  readonly property real wellRight: apiGeom.wellRight
  readonly property real wellBottom: apiGeom.wellBottom
  readonly property real connectionBottom: apiGeom.connectionBottom
  readonly property real connectionBottomCorner: apiGeom.connectionBottomCorner
  readonly property real barEdgeInset: apiGeom.barEdgeInset
  readonly property bool barJoinable: apiGeom.barJoinable
  readonly property real contentRise: apiGeom.contentRise
  readonly property bool surfaceShown: apiGeom.surfaceShown
  readonly property var morphFromRect: apiGeom.morphFromRect
  readonly property var morphToRect: apiGeom.morphToRect
  readonly property real morphEase: apiGeom.morphEase
  readonly property real morphX: apiGeom.morphX
  readonly property real morphY: apiGeom.morphY
  readonly property real morphW: apiGeom.morphW
  readonly property real morphH: apiGeom.morphH
  readonly property real morphFade: apiGeom.morphFade
  readonly property real contentOpacity: apiGeom.contentOpacity

  function tryStartMorphIn() { apiBehavior.tryStartMorphIn() }
  function stopMorph() { apiBehavior.stopMorph() }
  function beginMorphOut() { apiBehavior.beginMorphOut() }
  function flushSide(side) { apiGeom.flushSide(side) }
  function pillEdge(side) { apiGeom.pillEdge(side) }
  function sideAvail(side) { apiGeom.sideAvail(side) }
  function sideFlareReach(side) { apiGeom.sideFlareReach(side) }
  function sideTopCorner(side) { apiGeom.sideTopCorner(side) }
  function sideTopCornerY(side) { apiGeom.sideTopCornerY(side) }
  function sideBottomCorner(side) { apiGeom.sideBottomCorner(side) }
  function sideWellEdge(side) { apiGeom.sideWellEdge(side) }
  function flareCurve(side, inset) { apiGeom.flareCurve(side, inset) }
  function emitSegments(segments) { apiPaths.emitSegments(segments) }
  function reverseChain(chain) { apiPaths.reverseChain(chain) }
  function pillTopPath(inset, radius) { apiPaths.pillTopPath(inset, radius) }
  function connectionSide(side) { apiPaths.connectionSide(side) }
  function connectionPath() { apiPaths.connectionPath() }
  function liquidStopY(slab, pointY) { apiGeom.liquidStopY(slab, pointY) }
  function liquidStop(slab, pointY) { apiGeom.liquidStop(slab, pointY) }
  function liquidShade(slab, pointY) { apiGeom.liquidShade(slab, pointY) }
  function flareDescent(top) { apiPaths.flareDescent(top) }
  function connectionFillPath() { apiPaths.connectionFillPath() }
  function contentRisePath() { apiPaths.contentRisePath() }
  function svgArc(rx, ry, x, y, sweep) { apiGeom.svgArc(rx, ry, x, y, sweep) }
  function wellCornerRadius(rightSide) { apiGeom.wellCornerRadius(rightSide) }
  function flushWellEdge(rightSide, edge) { apiGeom.flushWellEdge(rightSide, edge) }
  function morphWellPath() { apiPaths.morphWellPath() }
  function neckFarInset() { apiPaths.neckFarInset() }
  function neckSide(side, fill) { apiPaths.neckSide(side, fill) }
  function neckPath(fill) { apiPaths.neckPath(fill) }
  function finishClose() { apiBehavior.finishClose() }
  function beginOpen() { apiBehavior.beginOpen() }
  function tryUnlockSlide() { apiBehavior.tryUnlockSlide() }
  function syncGrow() { apiBehavior.syncGrow() }
  function publishBarJoin() { apiBehavior.publishBarJoin() }
}
