.pragma library

function parseDetect(text) {
  const map = {}
  let display = null
  const lines = text.split("\n")
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i]
    const displayMatch = line.match(/^Display\s+(\d+)/)
    if (displayMatch) {
      display = parseInt(displayMatch[1], 10)
      continue
    }
    if (line.indexOf("Invalid display") === 0) {
      display = null
      continue
    }
    const connectorMatch = line.match(/DRM connector:\s*card\d+-(.+?)\s*$/)
    if (connectorMatch && display !== null && connectorMatch[1].indexOf("eDP") !== 0) {
      map[connectorMatch[1]] = display
    }
  }
  return map
}

function clampLevel(v) {
  return Math.min(1, Math.max(0, v))
}

function readExt(display) {
  return "cur=$(ddcutil getvcp 10 --brief --display " + display
    + " 2>/dev/null | awk '$1 == \"VCP\" && $3 == \"C\" {print $4}')"
}

function script(ddcMap, delta) {
  const cases = Object.keys(ddcMap)
    .map(name => "  " + name + ") disp=" + ddcMap[name] + " ;;")
    .join("\n")
  const read = delta === null
  return [
    "cx=$(hyprctl cursorpos -j | tr -d ' \\n' | sed 's/.*\"x\":\\([-0-9]*\\).*/\\1/')",
    "cy=$(hyprctl cursorpos -j | tr -d ' \\n' | sed 's/.*\"y\":\\([-0-9]*\\).*/\\1/')",
    "mon=$(hyprctl monitors | awk -v cx=\"$cx\" -v cy=\"$cy\" '/^Monitor /{name=$2} /" +
      " at /{split($0,a,\" at \"); split(a[2],at,\"x\"); split(a[1],sz,\"@\"); split(sz" +
      "[1],wh,\"x\"); if (cx>=at[1] && cx<at[1]+wh[1] && cy>=at[2] && cy<at[2]+wh[2]) {" +
      "print name; exit}}')",
    "disp=\"\"",
    "case \"$mon\" in",
    cases,
    "esac",
    read ? "DELTA=\"\"" : "DELTA=" + delta,
    "clamp() { local v=$1; [ \"$v\" -lt 1 ] && v=1; [ \"$v\" -gt 100 ] && v=100; echo $v; }",
    "if [ -n \"$disp\" ]; then",
    "  if [ -z \"$DELTA\" ]; then",
    "    " + readExt("$disp"),
    "    if [ -n \"$cur\" ]; then echo \"EXT $mon $cur 100\"; fi",
    "  else",
    "    " + readExt("$disp"),
    "    if [ -n \"$cur\" ]; then",
    "      new=$(clamp $(( $cur + DELTA )))",
    "      ddcutil setvcp 10 $new --display $disp >/dev/null 2>&1",
    "      echo \"EXT $mon $new 100\"",
    "    fi",
    "  fi",
    "elif [ -z \"$mon\" ] || [ \"$mon\" = \"eDP-1\" ]; then",
    "  if [ -z \"$DELTA\" ]; then",
    "    cur=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%')",
    "    if [ -n \"$cur\" ]; then echo \"INT $mon $cur 100\"; fi",
    "  else",
    "    cur=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%')",
    "    if [ -n \"$cur\" ]; then",
    "      new=$(clamp $(( $cur + DELTA )))",
    "      brightnessctl set ${new}% >/dev/null 2>&1",
    "      echo \"INT $mon $new 100\"",
    "    fi",
    "  fi",
    "else",
    "  echo \"SKIP $mon 0 100\"",
    "fi"
  ].join("\n")
}

function syncIntScript() {
  return "cur=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%')\n"
    + "if [ -n \"$cur\" ]; then echo \"INT eDP-1 $cur 100\"; fi"
}

function cancelPrefix(restoreRunning, cancelPath) {
  if (restoreRunning && cancelPath.length > 0) {
    return "touch " + cancelPath + "\n"
  }
  return ""
}

function extScript(ddcMap, delta, prefix) {
  const names = Object.keys(ddcMap)
  const name = names[0]
  const disp = ddcMap[name]
  return prefix + [
    "clamp() { local v=$1; [ \"$v\" -lt 0 ] && v=0; [ \"$v\" -gt 100 ] && v=100; "
      + "echo $v; }",
    readExt(disp),
    "if [ -n \"$cur\" ]; then",
    "  new=$(clamp $(( $cur + " + delta + " )))",
    "  ddcutil setvcp 10 $new --display " + disp + " >/dev/null 2>&1",
    "  echo \"EXT " + name + " $new 100\"",
    "fi"
  ].join("\n")
}

function intScript(delta, prefix) {
  return prefix + [
    "clamp() { local v=$1; [ \"$v\" -lt 0 ] && v=0; [ \"$v\" -gt 100 ] && v=100; "
      + "echo $v; }",
    "cur=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%')",
    "if [ -n \"$cur\" ]; then",
    "  new=$(clamp $(( $cur + " + delta + " )))",
    "  brightnessctl set ${new}% >/dev/null 2>&1",
    "  echo \"INT eDP-1 $new 100\"",
    "fi"
  ].join("\n")
}

function dimScript(ddcMap) {
  const names = Object.keys(ddcMap)
  const lines = []
  for (let i = 0; i < names.length; i++) {
    const name = names[i]
    const disp = ddcMap[name]
    lines.push(readExt(disp))
    lines.push("if [ -z \"$cur\" ] || [ \"$cur\" = \"0\" ]; then echo \"SKIP "
      + name + "\"; else")
    lines.push("  echo \"DIM " + name + " $cur " + disp + "\"")
    lines.push("  ddcutil setvcp 10 0 --display " + disp + " >/dev/null 2>&1")
    lines.push("fi")
  }
  lines.push("cur=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%')")
  lines.push("if [ -z \"$cur\" ] || [ \"$cur\" = \"0\" ]; then echo \"SKIP eDP-1\"; else")
  lines.push("  echo \"DIM eDP-1 $cur x\"")
  lines.push("  brightnessctl set 0% >/dev/null 2>&1")
  lines.push("fi")
  return lines.join("\n")
}

function restoreScript(preDim, dimDisplays, cancelPath) {
  const names = Object.keys(preDim)
  const lines = []
  const cancel = cancelPath
  if (preDim["eDP-1"] !== undefined) {
    lines.push("[ ! -e " + cancel + " ] && brightnessctl set "
      + preDim["eDP-1"] + "% >/dev/null 2>&1")
    lines.push("[ ! -e " + cancel + " ] && echo \"RST eDP-1 "
      + preDim["eDP-1"] + " 100\"")
  }
  for (let i = 0; i < names.length; i++) {
    const name = names[i]
    const value = preDim[name]
    const display = dimDisplays[name]
    if (display !== undefined) {
      lines.push("timeout -s KILL 8 bash -c 'until [ -e " + cancel
        + " ] || ddcutil setvcp 10 " + value + " --display " + display
        + "; do sleep 1; done; [ ! -e " + cancel + " ]' >/dev/null 2>&1"
        + " && echo \"RST " + name + " " + value + " 100\" &")
    }
  }
  lines.push("wait")
  return lines.join("\n")
}
