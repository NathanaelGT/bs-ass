.pragma library

var knownMimes = ({
  txt: "text/plain",
  log: "text/plain",
  ini: "text/plain",
  conf: "text/plain",
  md: "text/markdown",
  json: "application/json",
  yml: "application/yaml",
  yaml: "application/yaml",
  toml: "application/toml",
  js: "text/javascript",
  mjs: "text/javascript",
  qml: "text/x-qml",
  nix: "application/x-nix",
  py: "text/x-python",
  rs: "text/rust",
  go: "text/x-go",
  sh: "application/x-shellscript",
  css: "text/css",
  html: "text/html",
  xml: "application/xml",
  csv: "text/csv",
  png: "image/png",
  jpg: "image/jpeg",
  jpeg: "image/jpeg",
  gif: "image/gif",
  webp: "image/webp",
  svg: "image/svg+xml",
  pdf: "application/pdf",
  mp4: "video/mp4",
  m4v: "video/mp4",
  mkv: "video/x-matroska",
  webm: "video/webm",
  mov: "video/quicktime",
  avi: "video/x-msvideo",
  sqlite: "application/vnd.sqlite3",
  sqlite3: "application/vnd.sqlite3",
  ttf: "font/ttf",
  otf: "font/otf",
  ttc: "font/collection",
  woff: "font/woff",
  woff2: "font/woff2"
})

function mimeCommand(path) {
  const script = "if grep -Iq . \"$1\" 2>/dev/null; " +
    "then echo text/plain; " +
    "elif command -v file >/dev/null 2>&1; " +
    "then exec file -b --mime-type -- \"$1\"; " +
    "else exec xdg-mime query filetype \"$1\"; fi"
  return ["sh", "-c", script, "sh", path]
}

function textCommand(path, lines, count, lineChars) {
  const script = "set -o pipefail; " +
    "if [ \"$4\" = 1 ]; then " +
    "LC_ALL=C gawk 'END { print NR }' < \"$1\" || exit; fi; " +
    "head -n \"$2\" -- \"$1\" | " +
    "LC_ALL=C.UTF-8 gawk -v width=\"$3\" " +
    "'{ print substr($0, 1, width) }' | " +
    "bat --color=always --style=plain " +
    "--theme 'Catppuccin Mocha' --file-name \"$1\""
  return [
    "sh", "-c", script, "sh", path, String(lines), String(lineChars),
    count ? "1" : "0"
  ]
}

function thumbCommand(script, source, path, file, width, height, page) {
  return [
    script, source, path, file,
    String(width), String(height), String(page)
  ]
}

function convertCommand(source, tempPath) {
  const script = "mkdir -p \"${2%/*}\" && " +
    "exec magick \"$1[0]\" -thumbnail '1024x1024>' \"png:$2\""
  return ["sh", "-c", script, "sh", source, tempPath]
}

function parseColumns(text) {
  try {
    const columns = JSON.parse(text)
    return Array.isArray(columns) ? columns : []
  } catch (error) {
    return []
  }
}

function tempPathFor(processId, screenId) {
  const suffix = screenId.length > 0 ?
    screenId.replace(/[^A-Za-z0-9_-]/g, "_") : "panel"
  return "/tmp/quickshell/explorer-preview-" + processId + "-" +
    suffix + ".png"
}

function cleanupCommand(processId, thumbDir) {
  const script = "for dir in /tmp/quickshell/explorer-thumbs-*; do " +
    "base=${dir##*/explorer-thumbs-}; pid=${base%%-*}; " +
    "if [ \"$dir\" != \"$2\" ] && " +
    "{ [ \"$pid\" = \"$1\" ] || [ ! -d \"/proc/$pid\" ]; }; " +
    "then rm -rf -- \"$dir\"; fi; done"
  return ["sh", "-c", script, "sh", processId, thumbDir]
}
