Part of [testing.md](testing.md).

## Explorer

Opens at `~/dev`; one `find` pass per directory, sorted in JS, rendered as a
virtualized visible-row slice. The directory engine behind these seams — the read
queue, chunked parse, `/etc/passwd` + `/etc/group` + `/proc/self/status` maps, the
bounded `stat -L` link pass and the visible-count queue — is
`services/explorer/ExplorerDir.qml`; the panel keeps its cache, sort and staleness policy.
The preview engine (MIME probing, `bat` text, PDF/video WebP thumbnails, the
`magick` PNG fallback and its temp file) is `services/explorer/ExplorerPreview.qml`.
Symlinks are followed for classification
(`find -H` on the starting point, `%Y` for each child's target type), so a
symlink to a directory counts as a directory; `explorerState` reports the
selected row's `selectedIsLink`, `selectedBroken`, `selectedUnreadable` and
`selectedLinkTarget`. Readability uses the applicable POSIX class: owner bits
when the row UID matches, else group bits when the shell's group list (`Gid:`
plus supplementary `Groups:` in `/proc/self/status`) contains the row GID, else
other bits; a directory needs `r+x`, and root is always readable. For symlink
rows the target's mode/uid/gid come from one bounded `stat -L` pass over only
the links whose target is a directory (run only when the listing contains such
links, chunked at 1000 paths), so an unreadable target is dimmed and
refused like a real unreadable directory; POSIX ACLs are still ignored (known
limit). `test explorerEnter` on a dimmed or broken row returns false without
changing `path` or `selection`; assert both before and after. The preview reports
`previewReason` (`permission-denied` for the cheap readability rejection or a
`find` denial, `timed-out` for a read or probe stopped after 15 s, `target-missing` /
`symlink-loop` for a broken link) alongside
`previewError`. `explorerState` also adds `slowRead`/`spinnerVisible` for the
current read, `parentSlow`/`parentSpinnerVisible` for the parent column and
`previewSlow`/`previewSpinnerVisible` for the preview column; each 150 ms timer
only marks its own read slow, so a fast fixture reports `readMs < 150` with
every flag false. `readMs` times the `find` process only; `buildMs` and `sortMs`
time the chunked JS build and the sort that follow it, which dominate the cost
for `/nix/store`. `/nix/store` (76k entries, seconds here) is the slow fixture —
capture while `spinnerVisible:true`.
`test explorerState` dumps open/path, selection
index and name, entry count, `readMs` for the last read, the parent/preview
paths and counts, the visible row window and names, the `hidden` flag, the
`previousPath` slot, `motionPending`, `dragActive` (true only while a row drag
is in flight), the per-directory `cursorMemory` dump and
`viewportRows`; `test explorerMove <delta>` moves the cursor, `test
explorerSelect <name>` selects a row by name (idempotent, for ending a
fast-move test on a known row), `test explorerEnter` / `test explorerLeave`
mirror `l` / `h` (poll `explorerState` until `loading:false` afterwards), `test
explorerScrollEnd` jumps the current column to its last rows, and `test
explorerNavigate <path>` loads any absolute directory (testing `~/dev` is the
open default). `explorerState` also reports the preview: `previewKind`
(`dir`/`text`/`image`/`meta`), `previewTarget` (the selected path the preview
belongs to), `previewMime`, `previewLineCount`, `previewError` and
`previewImageState`/`previewImageSource`, plus the directory preview's
`previewPath`/`previewCount`. Text previews add `previewLineLimit` (lines
requested so far), `textVisibleLines`, `textLineHeight`, `textBodyHeight` and
`textContentY` (a multiple of `textLineHeight` at rest; a wheel notch is
three lines). `selectedInfo` is the path line's info text and `previewTotalLines` the
counted line total (-1 when not counted). PDFs add `previewPages`, `previewPagesLoaded` and
`scrolls.pages` (a multiple of the pane height at rest); there is no scroll seam, so drive
lazy loading with a `dotool`
`mouseto` then `wheel` in one session (a wheel before any pointer motion is
dropped). An image Qt cannot decode is
converted once with `magick` into
`/tmp/quickshell/explorer-preview-<pid>-<screen>.png` and re-loaded: poll
`previewImageState` through `converting` to `ready` and assert
`previewImageSource:"converted"` (native decodes report `native`). A failed
conversion ends in the metadata view with `previewImageState:"error"`,
`previewReason:"image-unsupported"` and no temp PNG; moving the selection or
closing the panel deletes the temp file.
SQLite: `previewKind:"sqlite"` adds `previewTables` (`type`, `name`, `count`,
-1 when not counted, `withoutRowid`, `columns` with `name`/`pk`/`type`),
`tableHover` and `scrolls.tables`. `test explorerTableOpen <name>` mirrors a
click on a table card, `test explorerTableSort <column>` a header click (asc,
desc, off), `test explorerTablePage <page>` a pager click (0-based; in key
mode only pages already visited or the next one), and `test
explorerTableFilter <text>` sets the filter box (applied 300 ms later; quote a
text with spaces). `explorerState.table` is null or reports `name`, `page`,
`cursor` (key paging), `sort`, `desc`, `filter`, `total`, `hasMore`,
`loading`, `error`, `range`, `rows` (cell texts), `widths`, `column` (the
keyboard header cursor) and `contentX`;
`scrolls.grid` is the row grid. The Explorer holds keyboard focus, so a
`dotool` click on the filter box followed by `type` does reach it: Enter
applies and hands focus back (`h` then closes the table), Esc clears a
non-empty filter, then hands focus back to the table on an empty one. A
`dotool` click anywhere else while the filter is focused only releases it.
Preview keyboard focus: `test explorerKey l` on a text, PDF or SQLite row
focuses the preview (`explorerState.previewFocused`, plus `tableSelection`
for the card cursor); `explorerKey` then drives `j`/`k`/`g`/`G`/`h`/`l`/`s`/
`[`/`]`/`/` there, but passes no key code, so `Ctrl-d`/`Ctrl-u`, arrows and
Esc need real `dotool` keys (`key ctrl+d`, `key esc`; `escape` is not a
dotool key name). Never send Enter with real keys unless the preview is
focused on a table list: on a file row it opens the actions menu, and a
second Enter runs its first action (VS Code).
Archives: selecting an archive gives `previewKind:"dir"` with its top level,
and `test explorerEnter` / `explorerLeave` walk in and out of it (the path
continues past the archive file, e.g. `…/t.zip/b`). `test explorerNavigate`
straight to a path inside an archive only works after the archive was
selected or entered in this panel session (the index is dropped on close).
A failed archive reports `previewReason:"archive-error"` with
`previewError` "Encrypted archive" or "Cannot read archive"; an encrypted
member previews as `meta` with "Encrypted file". `explorerActionOpen` returns
false inside an archive and on an archive row. Fixtures: `bsdtar -a -cf x.zip
dir`, `7z a -p… -mhe=on` for header encryption, `7z a -tzip -p…` for an
encrypted zip, and a sparse `truncate -s 300M x.tar.gz` for the size limit.
Multi-key and modifier
motions have seams: `test explorerMotion <gg|G|halfDown|halfUp>` mirrors
`gg`, `G` and `Ctrl-d`/`Ctrl-u` (half a viewport, cursor kept visible), `test
explorerHome` mirrors `~`, `test explorerBack` mirrors `-` (one step back to
the directory visited immediately before the current one), and `test
explorerHidden <true|false>` sets the `.` toggle idempotently (hidden entries
are shown on every open; the toggle is never saved). None of them move the
real cursor or focus; real keys rely on the panel's exclusive keyboard focus.
`explorerState` adds `scrolls` with each pane's `contentY`/`maxScroll`/
`animating` (parent/current/preview plus the text preview) and `active`, the
driver that received the last wheel, so wheel routing is asserted without
screenshots; the wheel itself has no synthetic seam.

Search: `test explorerSearch <query>` opens the inline prompt if needed and
sets the query through the prompt's `TextInput` (the same path as typing;
idempotent, empty string clears the draft), `test explorerSearchCommit` /
`test explorerSearchCancel` mirror Enter / Esc (Enter keeps the jump and the
query, Esc restores the selection and scroll from before `/` and reactivates
the previously committed query), and `test explorerSearchStep <n|N>` cycles
the committed matches with wrap-around (false when no query is committed).
`test explorerState` adds `searchOpen`, `searchQuery` (draft while open,
committed afterwards), `searchMatches` (matching row indices) and `searchIndex`
(its position in `searchMatches`, -1 when none). Matches are highlighted, rows
are never hidden, and the jump/step is deterministic; real `/`, letters, Esc
and Enter work because the prompt takes keyboard focus.

Sort and Linemode: `test explorerSort <n|N|m|M|s|S|e|E>` sorts the current,
parent and preview listings by name/mtime/size/extension (uppercase reverses
that key's default direction; directories stay first), and
`test explorerLinemode <s|m|p|o|n>` sets the current column's right-aligned
field (size with a directory item count, mtime, permissions, owner:group,
none). Both are independent and reset to name / none on every open.
`test explorerKey <text>` feeds one Normal-mode key through the real handler,
so the `,`/`m` prefixes and the cancel-on-non-match rule are asserted without
injected input (a `,q` must not close the panel or sort). `explorerState` adds
`sort`, `sortReverse`, `sortLabel`, `linemode` and `pendingPrefix`;
`test explorerRow <index> <current|parent|preview>` (both arguments required)
returns that row's name/kind/linemode text plus size/mtime/mode/owner:group, so
ordering and field values are asserted without a screenshot. Directory counts are read only for
visible rows, one bounded `find -maxdepth 1` per directory. Entering,
revealing into or refreshing a directory counts them again; the old count stays
until the new one arrives.

Bookmarks: `test explorerBookmarkState` dumps the twelve slots
(`number`/`path`/`exists`) plus `loaded`; `exists` is refreshed on load, on
every change and on each open, so poll it after editing the filesystem.
`test explorerBookmark` mirrors `b` on the selected row (a directory
adds/removes it in the first free slot, a file flashes `Only directories can
be bookmarked`); `test explorerBookmarkJump <n>` mirrors F1–F12 (`false` for
an empty slot or while a previous check is still running; the jump verifies
the directory with one `test -d`, so poll `explorerState.path` afterwards; a
missing directory leaves the path unchanged and shows `Bookmark missing` in
the preview);
`test explorerBookmarkOverlay <true|false>` opens/closes the modal list
(idempotent); `test explorerBookmarkMove <±1>` mirrors `j`/`k`,
`test explorerBookmarkReorder <±1>` mirrors `J`/`K` (F-numbering follows the
new order) and `test explorerBookmarkDelete` mirrors `d`.
`explorerState` adds `bookmarkOpen`, `bookmarkSelection` and `flash` (the
transient hint text). Close the overlay with `B` (or Esc) before driving
Normal-mode keys; while it is open every key is consumed. State lives in
`~/.local/state/quickshell/explorer.json` (`{"slots":[...]}`), written on
change; delete the file to reseed F1 with `~/dev` on the next start.

Zoxide jump: `z` opens a modal overlay whose input lists the top four
`zoxide query` matches live (empty input lists the top directories; the
current directory is excluded). `test explorerZoxide <query>` opens it if
needed and sets the text through the input (false while another overlay or the
search prompt is open), `test explorerZoxideMove <±1>` mirrors ↑/↓,
`test explorerZoxideAccept` mirrors Enter (deferred until a running query
ends), `test explorerZoxidePick <index>` mirrors F<index+1> and
`test explorerZoxideClose` mirrors Esc. A pick also runs `zoxide add <path>`,
which raises that path in the user's real database: pick a throwaway directory
added with `zoxide add`, then `zoxide remove` it. `explorerState` adds
`zoxideOpen`, `zoxideQuery`, `zoxideResults`, `zoxideSelection`,
`zoxideStatus` (shown when there are no results) and `zoxideBusy`.

Path actions: Enter on any row (file or directory, except an archive or
anything inside one) opens a modal overlay
listing the seven actions with their letters and the selection on the first;
`j`/`k` move it, Enter runs the selected action, Esc closes only the overlay,
and a letter runs that action at once. While it is open every key is
consumed. Shift+Enter opens it for the current directory instead of the
selected row, and so does Enter in an empty directory.
`test explorerActionOpen` mirrors Enter, `test explorerActionOpenCurrent`
mirrors Shift+Enter,
`test explorerActionMove <±1>` mirrors `j`/`k`, `test explorerActionClose`
mirrors Esc, and `test explorerActionRun <letter>` runs the action through
the same path as the overlay (REAL: `c`, `t`, `o`, `v` and `s` launch
windows — announce first and close them afterwards — `y` overwrites the
clipboard). Every action closes the Explorer. `explorerState` adds
`actionOpen`, `actionSelection`, `actionPath`, `actionLetters`,
`actionLabels` and `actionCommands` (the argument array each action would run,
null for Send to phone). Hyprland starts each action (`Hypr.launch` quotes the
arguments), so it gets the session environment, not the shell's: `c` is
`code <path>`, `t` is `kitty -d <dir>`, `o` is `xdg-open <path>`, `y` is
`wl-copy <path>`, `v` is `kitty -d <dir> -e nvim <path>`, `s` is
`strata <dir>`; `dir` is the selected directory or a file's parent.
`p` (Send to phone) does not close anything: it swaps the overlay to a phone
chooser (`phoneMenu`) listing every paired KDE Connect phone in id order, F1
for the first; an unreachable one is muted and F-key/Enter on it does
nothing. F-keys, `j`/`k`, Enter and Esc work there; `explorerKey` passes no
key code, so `test explorerPhoneSend <index>` stands in for F<index+1>/Enter
(false on an offline phone). A send is REAL (`kdeconnect-cli --share`):
announce first, check the phone's `Download/` over the KDE Connect SFTP mount
and delete the file afterwards. A send closes only the overlay and flashes
"Sending to <name>". `explorerState` adds `phoneMenu` and `phones`
(name/reachable/route).

Drag and drop: a row drag is a native Qt `Drag.Automatic` and has no driver
seam, so verify it with input injection (`dotool`), announced 2 s ahead with
`quickshell ipc call notify send ... normal` per `AGENTS.md`. Press the row
(`mouseto` fraction of the 3840x1080 layout, `buttondown left`), move past the
10 px threshold, hold over the drop target and `buttonup left`; confirm with
the target application's own readback and a `grim` capture. `explorerState`
reports `dragActive`, true only while a drag is in flight, and `dragPath`, the
source the drag started from. The Explorer closes
on every drag end, drop or cancel (Qt Quick reports `IgnoreAction` for both),
so assert `explorerState.open:false` and `dragActive:false` afterwards rather
than expecting a success signal; a release back inside the card also closes.
A lost button release is recovered by the next key (`test explorerKey` clears
`dragActive` and closes) or by any close of the panel, which also clears it.

Cache, watch and preload (docs/adr/0021): `test explorerCacheState` dumps the
panel's `listings` (per cached directory: `count`, `stamp`, `watched`), the
`previews` records in LRU order, `previewHits`/`previewMisses`, the `probes`
item-count cache, the `watched` set handed to `inotifywait`, the pending
`readQueue`/`previewQueue` and the `preloadImages` URLs. The panel closes on
focus changes and cursor exit, so reopen it (`openPanel explorer eDP-1`) before
each step of a scripted run. Assert instant navigation by reading
`explorerState` right after `explorerMove`/`explorerEnter` with no sleep: a
cached target already reports its `previewKind` and a non-loading column.
Preloads settle ~150 ms after the cursor stops, so sleep ~1.5 s before reading
`previews`. Live updates need a real change on disk in a directory the panel
watches (`touch`, append, `mv`, `rm` in a temp directory), then ~2 s for the
250 ms settle plus re-read; `ps` should show one `inotifywait -m` per
`watched` path while open and none after close. Directories over 20,000 items are not watched;
under the name sort their
preview shows only the first rows (`services/explorer-head.sh`, no full
read), under other sorts `previewReason: large-directory` instead
(`/nix/store/.links`). Entering a directory probed over 5,000 items under the
name sort shows those first rows (`count` = two viewports, `loading:true`)
before the full listing replaces them with the cursor kept on the same name. `explorerCacheState`
lists `heads` (paths with first rows kept). Mouse: a click in the parent
column jumps there, a click in the preview column enters it on that row, the
back/forward buttons are `h`/`l`; `dotool` has no side buttons, so press them
through a `python3-evdev` `UInput` (`BTN_SIDE`/`BTN_EXTRA`) after a 1 px motion.
`explorerState` reports `pointerRow` (the current-column row under the
pointer, -1 outside it); preloads cover it ±4. Each `dotool` run is a fresh
device that drops its first events: start the session with `sleep 0.6`, and
`mouseto` a different spot first when the pointer already sits on the target.
Row icons come from the vendored theme under `assets/material-icons/`
(regenerate with `tools/material-icons/vendor.py`); judge them with a `grim`
crop, `explorerState` does not report them.
