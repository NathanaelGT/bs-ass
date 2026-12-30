.pragma library

function memorySpeed(spdTck) {
  if (spdTck <= 0) {
    return 0
  }
  const mhz = Math.round(2000000 / spdTck)
  const stds = [1600, 1866, 2133, 2400, 2600, 2800, 2933, 3200, 3600, 4000, 4400,
    4800, 5200, 5600, 6000, 6400, 6800, 7200, 7600, 8000, 8533, 9600]
  let best = 0
  let dist = Infinity
  for (let i = 0; i < stds.length; i++) {
    const d = Math.abs(stds[i] - mhz)
    if (d < dist) {
      dist = d
      best = stds[i]
    }
  }
  return best
}

function pctFor(root, key) {
  if (key === "cpu") {
    return Math.max(0, Math.min(100, root.cpuUsage))
  }
  if (key === "mem") {
    return root.memTotal > 0 ? Math.max(0, Math.min(100, root.memUsed / root.memTotal * 100)) : 0
  }
  if (key === "gpu") {
    return Math.max(0, Math.min(100, root.gpuUsage))
  }
  if (key === "igpu") {
    return Math.max(0, Math.min(100, root.igpuUsage))
  }
  return 0
}

function stripBrand(name) {
  const brand = new RegExp("^(\\d+(st|nd|rd|th) Gen\\s+|" +
    "(AMD|Intel|NVIDIA|GeForce|Snapdragon|Qualcomm|Apple|VIA|Core|Xeon|Celeron|Pentium)" +
    "(\\(R\\)|\\(TM\\)|\\(C\\))?\\s+)")
  const kind = /\s+(CPU|GPU)$/
  let out = name.trim()
  let changed = true
  while (changed) {
    changed = false
    if (brand.test(out)) {
      out = out.replace(brand, "")
      changed = true
    }
    if (kind.test(out)) {
      out = out.replace(kind, "")
      changed = true
    }
  }
  return out.length > 0 ? out : name.trim()
}

function subtitleFor(root, key) {
  if (key === "cpu") {
    return root.cpuName.length > 0 ? stripBrand(root.cpuName) : "Processor"
  }
  if (key === "mem") {
    const gens = {
      1: "DDR5",
      2: "LPDDR5X",
      3: "LPDDR5",
      4: "LPDDR4X"
    }
    const gen = gens[root.spdType]
    if (gen && root.memSpeed > 0) {
      return gen + " " + root.memSpeed + "MHz"
    }
    return "System RAM"
  }
  if (key === "gpu") {
    return root.gpuName.length > 0 ? stripBrand(root.gpuName) : "NVIDIA GPU"
  }
  if (key === "igpu") {
    return root.igpuName.length > 0 ? stripBrand(root.igpuName) : "AMD Radeon (iGPU)"
  }
  return ""
}

function statsFor(root, key) {
  if (key === "cpu") {
    return [
      {
        label: "Clock",
        value: root.cpuClock.toFixed(2),
        unit: "GHz"
      },
      {
        label: "Temperature",
        value: root.cpuTemp >= 0 ? Math.round(root.cpuTemp) : "N/A",
        unit: root.cpuTemp >= 0 ? "°C" : undefined
      },
      root.cpuWatt > 0 ? {
        label: "Power",
        value: root.cpuWatt.toFixed(1),
        unit: "W"
      } : {
        label: "Power",
        value: "N/A"
      }]
  }
  if (key === "mem" && root.memPage === 1) {
    const stored = fmtBytesParts(root.tmpfsUsed)
    const inRam = fmtBytesParts(root.shmemUsed)
    const swapped = fmtBytesParts(Math.max(0, root.tmpfsUsed - root.shmemUsed))
    return [
      {
        label: "Stored",
        value: stored.num,
        unit: stored.unit
      },
      {
        label: "In RAM",
        value: inRam.num,
        unit: inRam.unit
      },
      {
        label: "Swapped",
        value: swapped.num,
        unit: swapped.unit
      }
    ]
  }
  if (key === "mem") {
    const zswap = fmtBytesParts(root.zswapPool)
    const zram = fmtBytesParts(root.zramUsed)
    const swap = fmtBytesParts(root.swapfileUsed)
    return [
      {
        label: "Zswap",
        value: zswap.num,
        unit: zswap.unit
      },
      {
        label: "ZRAM",
        value: zram.num,
        unit: zram.unit
      },
      {
        label: "Swap file",
        value: swap.num,
        unit: swap.unit
      }
    ]
  }
  if (key === "gpu") {
    return [
      {
        label: "Clock",
        value: root.gpuClock.length > 0 ? root.gpuClock : "0",
        unit: root.gpuPstate.length > 0 ? "MHz · " + root.gpuPstate : "MHz"
      },
      {
        label: "Temperature",
        value: Math.round(root.gpuTemp),
        unit: "°C"
      },
      {
        label: "Power",
        value: root.gpuWatt.toFixed(1),
        unit: "W"
      }
    ]
  }
  if (key === "igpu") {
    return [
      {
        label: "Clock",
        value: Math.round(root.igpuClock),
        unit: "MHz"
      },
      {
        label: "Temperature",
        value: Math.round(root.igpuTemp),
        unit: "°C"
      },
      {
        label: "Power",
        value: root.igpuWatt.toFixed(1),
        unit: "W"
      }
    ]
  }
  return []
}

function barFor(root, key) {
  if (key === "cpu") {
    return {
      label: "Load per thread",
      value: root.cpuThreads + " threads",
      ratio: 0,
      segments: root.cpuCores,
      mark: 0,
      mark2: 0,
      mark3: 0
    }
  }
  if (key === "mem") {
    const zram = Math.max(0, Math.min(root.zramUsed, root.memUsed))
    const zswap = Math.max(0, Math.min(root.zswapPool, root.memUsed - zram))
    const tmpfs = Math.max(0, Math.min(root.shmemUsed, root.memUsed - zram - zswap))
    return {
      label: "RAM",
      value: fmtBytes(root.memUsed) + " / " + fmtBytes(root.memTotal),
      ratio: root.memTotal > 0
        ? Math.max(0, Math.min(1, (root.memUsed - zram - zswap - tmpfs) / root.memTotal))
        : 0,
      segments: [],
      mark: root.memTotal > 0 ? Math.max(0, Math.min(1, zswap / root.memTotal)) : 0,
      mark2: root.memTotal > 0 ? Math.max(0, Math.min(1, zram / root.memTotal)) : 0,
      mark3: root.memTotal > 0 ? Math.max(0, Math.min(1, tmpfs / root.memTotal)) : 0
    }
  }
  if (key === "gpu") {
    return {
      label: "VRAM",
      value: fmtBytes(root.gpuVramUsed) + " / " + fmtBytes(root.gpuVramTotal),
      ratio: root.gpuVramTotal > 0 ? root.gpuVramUsed / root.gpuVramTotal : 0,
      segments: [],
      mark: 0,
      mark2: 0,
      mark3: 0
    }
  }
  if (key === "igpu") {
    return {
      label: "VRAM",
      value: fmtBytes(root.igpuVramUsed) + " / " + fmtBytes(root.igpuVramTotal),
      ratio: root.igpuVramTotal > 0 ? root.igpuVramUsed / root.igpuVramTotal : 0,
      segments: [],
      mark: 0,
      mark2: 0,
      mark3: 0
    }
  }
  return {
    label: "",
    value: "",
    ratio: 0,
    segments: [],
    mark: 0,
    mark2: 0,
    mark3: 0
  }
}

function pctNumFor(root, key) {
  const pct = pctFor(root, key)
  if (key === "gpu" || key === "igpu") {
    return Math.round(pct).toString()
  }
  return pct.toFixed(1)
}

function fmtBytesParts(b) {
  if (b > 999 * 1048576) {
    return {
      num: (Math.round(b / 1073741824 * 10) / 10).toFixed(1),
      unit: "GB"
    }
  }
  if (b > 999 * 1024) {
    return {
      num: Math.round(b / 1048576),
      unit: "MB"
    }
  }
  if (b > 999) {
    return {
      num: (Math.round(b / 1024 * 10) / 10).toFixed(1),
      unit: "KB"
    }
  }
  return {
    num: Math.round(b),
    unit: "B"
  }
}

function fmtBytes(b) {
  const p = fmtBytesParts(b)
  return p.num + " " + p.unit
}
