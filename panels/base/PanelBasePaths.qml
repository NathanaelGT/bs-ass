import QtQuick
import "../../theme"
import "../../services"

QtObject {
  id: root

  required property var panel
  required property var geom

  function emitSegments(segments) {
    let d = ""
    for (const segment of segments) {
      if (segment.c === "L") {
        d += ` L ${segment.p[0]} ${segment.p[1]}`
      } else if (segment.c === "A") {
        d += geom.svgArc(segment.rx, segment.ry, segment.p[0], segment.p[1], segment.sweep)
      } else {
        d += ` C ${segment.c1[0]} ${segment.c1[1]}`
          + ` ${segment.c2[0]} ${segment.c2[1]}`
          + ` ${segment.p[0]} ${segment.p[1]}`
      }
    }
    return d
  }

  function reverseChain(chain) {
    const points = [chain.start].concat(chain.segments.map(segment => segment.p))
    const segments = []
    for (let i = chain.segments.length - 1; i >= 0; i--) {
      const segment = chain.segments[i]
      if (segment.c === "L") {
        segments.push({
          c: "L",
          p: points[i]
        })
      } else if (segment.c === "A") {
        segments.push({
          c: "A",
          rx: segment.rx,
          ry: segment.ry,
          sweep: 1 - segment.sweep,
          p: points[i]
        })
      } else {
        segments.push({
          c: "C",
          c1: segment.c2,
          c2: segment.c1,
          p: points[i]
        })
      }
    }
    return {
      start: points[points.length - 1],
      segments: segments
    }
  }

  function pillTopPath(inset, radius) {
    const pill = panel.stemPill
    const arc = Math.max(radius - inset, 0)
    let d = geom.svgArc(arc, arc, pill.x + radius, pill.y + inset, 1)
    d += ` L ${pill.x + pill.width - radius} ${pill.y + inset}`
    return d + geom.svgArc(arc, arc, pill.x + pill.width - inset, pill.y + radius, 1)
  }

  function connectionSide(side) {
    const pill = panel.stemPill
    const hw = Theme.panelWellBorderWidth / 2
    const inward = -side
    const sweep = value => side < 0 ? value : 1 - value
    const pillRadius = Math.min(Theme.capsuleRadius, pill.height / 2)
    const pillX = geom.pillEdge(side) + inward * hw
    const bottom = geom.connectionBottom
    const flare = geom.flareCurve(side, hw)
    const flareSegments = [
      {
        c: "L",
        p: [flare.footX, flare.foot]
      },
      {
        c: "C",
        c1: [flare.handleX, flare.foot],
        c2: [flare.sideX, flare.handleY],
        p: [flare.sideX, flare.sideY]
      }
    ]
    const segments = []
    let start
    if (geom.wellBottom > 0) {
      const edge = geom.sideWellEdge(side)
      const edgeX = edge + inward * hw
      const corner = geom.sideBottomCorner(side)
      start = [edge + inward * corner, bottom - hw]
      segments.push({
        c: "A",
        rx: corner - hw,
        ry: corner - hw,
        sweep: sweep(1),
        p: [edgeX, bottom - corner]
      })
      if (!geom.flushSide(side)) {
        const topCorner = geom.sideTopCorner(side)
        const topCornerY = geom.sideTopCornerY(side)
        segments.push({
          c: "L",
          p: [edgeX, panel.dockY + topCornerY]
        })
        segments.push(topCorner > hw ? {
          c: "A",
          rx: topCorner - hw,
          ry: Math.max(topCornerY - hw, 0.01),
          sweep: sweep(1),
          p: [edge + inward * topCorner, panel.dockY + hw]
        } : {
          c: "L",
          p: [edgeX, panel.dockY + hw]
        })
        segments.push(...flareSegments)
      }
    } else {
      const corner = geom.connectionBottomCorner
      start = [geom.pillEdge(side) + inward * corner, bottom - hw]
      segments.push({
        c: "A",
        rx: corner - hw,
        ry: corner - hw,
        sweep: sweep(1),
        p: [pillX, bottom - corner]
      })
      const ledge = Math.max(
        0,
        Math.min(
          Theme.rowRadius,
          bottom - corner - flare.foot,
          geom.sideFlareReach(side) * geom.flareT
        )
      )
      if (!geom.flushSide(side) && bottom - corner >= flare.foot && ledge > 0) {
        segments.push({
          c: "L",
          p: [pillX, flare.foot + ledge]
        })
        segments.push({
          c: "A",
          rx: ledge,
          ry: ledge,
          sweep: sweep(0),
          p: [pillX - inward * ledge, flare.foot]
        })
        segments.push(...flareSegments)
      }
    }
    segments.push({
      c: "L",
      p: [pillX, pill.y + pillRadius]
    })
    return {
      start: start,
      segments: segments
    }
  }

  function connectionPath() {
    const pill = panel.stemPill
    if (!pill) {
      return ""
    }
    const hw = Theme.panelWellBorderWidth / 2
    const left = root.connectionSide(-1)
    const right = root.reverseChain(root.connectionSide(1))
    let d = `M ${left.start[0]} ${left.start[1]}` + root.emitSegments(left.segments)
    d += root.pillTopPath(hw, Math.min(Theme.capsuleRadius, pill.height / 2))
    return d + root.emitSegments(right.segments) + " Z"
  }

  function flareDescent(top) {
    const pill = panel.stemPill
    const left = pill.x
    const right = pill.x + pill.width
    const leftFlare = geom.flareCurve(-1, 0)
    const rightFlare = geom.flareCurve(1, 0)
    let d = ""
    if (geom.flushSide(-1)) {
      d += ` L ${left} ${leftFlare.foot}`
    } else {
      d += ` L ${left} ${Math.max(top, leftFlare.sideY)}`
        + ` C ${left} ${leftFlare.handleY} ${leftFlare.handleX}`
        + ` ${leftFlare.foot} ${leftFlare.footX} ${leftFlare.foot}`
    }
    if (geom.flushSide(1)) {
      d += ` L ${right} ${rightFlare.foot}`
    } else {
      d += ` L ${rightFlare.footX} ${rightFlare.foot}`
        + ` C ${rightFlare.handleX} ${rightFlare.foot} ${right}`
        + ` ${rightFlare.handleY} ${right} ${Math.max(top, rightFlare.sideY)}`
    }
    return d
  }

  function connectionFillPath() {
    const pill = panel.stemPill
    if (!pill) {
      return ""
    }
    const bw = Theme.panelWellBorderWidth
    const top = pill.y + Math.min(Theme.capsuleRadius, pill.height / 2)
    const left = pill.x
    const right = pill.x + pill.width
    let d = `M ${left} ${top}` + root.flareDescent(top)
    d += ` L ${right} ${top} L ${right - bw} ${top} L ${right - bw} ${pill.y + pill.height}`
    d += ` L ${left + bw} ${pill.y + pill.height} L ${left + bw} ${top}`
    return d + " Z"
  }

  function contentRisePath() {
    const pill = panel.stemPill
    if (!pill) {
      return ""
    }
    const top = panel.dockY - geom.contentRise
    return `M ${pill.x} ${top}` + root.flareDescent(top)
      + ` L ${pill.x + pill.width} ${top} Z`
  }

  function morphWellPath() {
    const hw = Theme.panelWellBorderWidth / 2
    const left = geom.flushWellEdge(false, geom.morphX + panel.contentOuterPad) + hw
    const right = geom.flushWellEdge(
      true, geom.morphX + geom.morphW - panel.contentOuterPad
    ) - hw
    const top = geom.morphY + hw
    const bottom = geom.morphY + geom.morphH - panel.contentOuterPad - hw
    const topLeft = Math.max(0, geom.wellCornerRadius(false) - hw)
    const topRight = Math.max(0, geom.wellCornerRadius(true) - hw)
    const low = Math.max(0, Theme.rowRadius - hw)
    let d = `M ${left} ${top + topLeft}`
    d += geom.svgArc(topLeft, topLeft, left + topLeft, top, 1)
    d += ` L ${right - topRight} ${top}`
    d += geom.svgArc(topRight, topRight, right, top + topRight, 1)
    d += ` L ${right} ${bottom - low}`
    d += geom.svgArc(low, low, right - low, bottom, 1)
    d += ` L ${left + low} ${bottom}`
    d += geom.svgArc(low, low, left, bottom - low, 1)
    return d + " Z"
  }

  function neckSide(side, fill) {
    const pill = panel.stemPill
    const k = 0.5523
    const hw = Theme.panelWellBorderWidth / 2
    const inward = -side
    const sweep = value => side < 0 ? value : 1 - value
    const far = root.neckFarInset()
    const pillRadius = Math.min(Theme.capsuleRadius, pill.height / 2)
    const edgeX = geom.pillEdge(side) + inward * hw
    const pillBottom = pill.y + pill.height - hw
    const wellTop = panel.dockY + hw
    const gap = far.gap
    const segments = []
    const pillCornerSegments = fill ? [] : [
      {
        c: "A",
        rx: far.pillCorner,
        ry: far.pillCorner,
        sweep: sweep(1),
        p: [edgeX, pillBottom - far.pillCorner]
      },
      {
        c: "L",
        p: [edgeX, pill.y + pillRadius]
      }
    ]
    if (geom.flushSide(side)) {
      const bridge = edgeX + inward * far.inset
      const topReach = far.inset - far.pillCorner
      const bottomReach = far.inset - far.wellCorner
      segments.push({
        c: "A",
        rx: bottomReach,
        ry: Math.min(bottomReach, gap / 2),
        sweep: sweep(0),
        p: [bridge, wellTop - Math.min(bottomReach, gap / 2)]
      })
      segments.push({
        c: "L",
        p: [bridge, pillBottom + Math.min(topReach, gap / 2)]
      })
      segments.push({
        c: "A",
        rx: topReach,
        ry: Math.min(topReach, gap / 2),
        sweep: sweep(0),
        p: [edgeX + inward * far.pillCorner, pillBottom]
      })
      segments.push(...pillCornerSegments)
      return {
        start: [edgeX + inward * far.wellCorner, wellTop],
        segments: segments
      }
    }
    const flare = panel.smoothstep((geom.neck - geom.neckZip) / (1 - geom.neckZip))
    const topFillet = gap / 2 * (1 - geom.neckZ)
    const anchor = geom.flushSide(-side)
      ? geom.pillEdge(-side) + side * (hw + far.inset)
      : pill.x + pill.width / 2
    const bridge = panel.lerp(
      anchor, edgeX + inward * (far.pillCorner + topFillet), geom.neckZ
    )
    const flareHeight = panel.lerp(gap - topFillet, geom.stemFlare + hw, flare)
    const flareTop = wellTop - flareHeight
    segments.push({
      c: "C",
      c1: [bridge + side * flareHeight * (1 - k), wellTop],
      c2: [bridge, flareTop + flareHeight * k],
      p: [bridge, flareTop]
    })
    if (flareTop < pillBottom + topFillet - 0.01) {
      segments.push({
        c: "L",
        p: fill ? [edgeX, pillBottom] : [edgeX, pill.y + pillRadius]
      })
    } else {
      segments.push({
        c: "L",
        p: [bridge, pillBottom + topFillet]
      })
      segments.push({
        c: "A",
        rx: topFillet,
        ry: topFillet,
        sweep: sweep(0),
        p: [bridge - inward * topFillet, pillBottom]
      })
      if (!fill) {
        segments.push({
          c: "L",
          p: [edgeX + inward * far.pillCorner, pillBottom]
        })
        segments.push(...pillCornerSegments)
      }
    }
    return {
      start: [bridge + side * flareHeight, wellTop],
      segments: segments
    }
  }

  function neckPath(fill) {
    const pill = panel.stemPill
    if (!pill) {
      return ""
    }
    const hw = Theme.panelWellBorderWidth / 2
    const coverY = panel.dockY + Theme.panelWellBorderWidth + 0.5
    const left = root.neckSide(-1, fill)
    const rightChain = root.neckSide(1, fill)
    const right = root.reverseChain(rightChain)
    let d = fill
      ? `M ${left.start[0]} ${coverY} L ${left.start[0]} ${left.start[1]}`
      : `M ${left.start[0]} ${left.start[1]}`
    d += root.emitSegments(left.segments)
    d += fill
      ? ` L ${right.start[0]} ${right.start[1]}`
      : root.pillTopPath(hw, Math.min(Theme.capsuleRadius, pill.height / 2))
    d += root.emitSegments(right.segments)
    return fill ? d + ` L ${rightChain.start[0]} ${coverY} Z` : d
  }

  function neckFarInset() {
    const pill = panel.stemPill
    const hw = Theme.panelWellBorderWidth / 2
    const gap = panel.dockY - pill.y - pill.height + Theme.panelWellBorderWidth
    const pillCorner = Math.max(
      0,
      Math.min(Theme.capsuleRadius, pill.height / 2) * (1 - geom.neckZ) - hw
    )
    const wellCorner = Math.max(0, Theme.rowRadius * (1 - geom.neckZ) - hw)
    const farCorner = Math.max(pillCorner, wellCorner)
    return {
      pillCorner: pillCorner,
      wellCorner: wellCorner,
      inset: farCorner + Math.min(gap / 2, farCorner),
      gap: gap
    }
  }
}
