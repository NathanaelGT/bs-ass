import QtQuick
import Quickshell

QtObject {
  id: root

  property var host: null

  function open() {
    const clean = "mkdir -p " + host.imageTmpDir
      + "; rm -f " + host.imageTmpDir + "/hist-*.png "
      + host.imageTmpDir + "/avatar-*.png " + host.imageTmpDir + "/*.img"
    host.run(["bash", "-lc", clean])
    const cutoff = "strftime('%s','now') - " + host.retentionDays * 86400
    const init = "PRAGMA journal_mode=WAL;"
      + " CREATE TABLE IF NOT EXISTS notifications ("
      + "id INTEGER PRIMARY KEY AUTOINCREMENT, ts INTEGER NOT NULL, "
      + "app_name TEXT, app_icon TEXT, desktop_entry TEXT, summary TEXT, "
      + "body TEXT, urgency INTEGER DEFAULT 1, actions TEXT, "
      + "transient INTEGER DEFAULT 0, deleted_at INTEGER, image BLOB);"
      + " CREATE TABLE IF NOT EXISTS meta ("
      + "key TEXT PRIMARY KEY, value TEXT);"
      + " CREATE TABLE IF NOT EXISTS avatars ("
      + "key TEXT PRIMARY KEY, image BLOB NOT NULL, updated_at INTEGER NOT NULL);"
      + " DELETE FROM notifications WHERE ts < " + cutoff + ";"
      + " DELETE FROM avatars WHERE key NOT IN ("
      + "SELECT app_name || char(31) || summary FROM notifications "
      + "WHERE deleted_at IS NULL AND app_name IS NOT NULL "
      + "AND summary IS NOT NULL);"
    host.run([host.sqlite, host.dbPath, init], code => {
      const avatarsSql = "SELECT key,updated_at FROM avatars"
      host.run([host.sqlite, "-json", host.dbPath, avatarsSql], (c0, out0) => {
        const keys = {}
        if (c0 === 0 && out0.trim().length > 0) {
          try {
            const rows = JSON.parse(out0)
            for (let i = 0; i < rows.length; i++) {
              if (rows[i].key) {
                keys[rows[i].key] = rows[i].updated_at
              }
            }
          } catch (e) {}
        }
        host.avatarKeys = keys
        const seenSql = "SELECT value FROM meta WHERE key='lastSeen'"
        host.run([host.sqlite, "-json", host.dbPath, seenSql], (c, out) => {
          let seen = 0
          if (c === 0 && out.trim().length > 0) {
            try {
              const rows = JSON.parse(out)
              if (rows.length > 0) {
                seen = parseInt(rows[0].value) || 0
              }
            } catch (e) {}
          }
          if (seen > host.lastSeen) {
            host.lastSeen = seen
          }
          const countSql = "SELECT COUNT(*) AS n FROM notifications "
            + "WHERE deleted_at IS NULL AND ts > " + seen
          host.run([host.sqlite, "-json", host.dbPath, countSql], (c2, out2) => {
            if (host.lastSeen <= seen && c2 === 0 && out2.trim().length > 0) {
              try {
                host.unreadCount = JSON.parse(out2)[0].n || 0
              } catch (e) {}
            }
            host.fetchPage(host.initialCount, true)
          })
        })
      })
    })
  }

  function fetchPage(limit, initial, onDone) {
    const offset = host.history.length
    const cols = "n.id,n.ts,n.app_name,n.app_icon,n.desktop_entry,n.summary,"
      + "n.body,n.urgency,n.actions,n.transient,"
      + "CASE WHEN a.image IS NOT NULL THEN 'avatar' "
      + "WHEN n.image IS NOT NULL THEN 'image' ELSE '' END AS image_kind"
    const selectSql = "SELECT " + cols + " FROM notifications n "
      + "LEFT JOIN avatars a ON a.key = n.app_name || char(31) || n.summary "
      + "WHERE n.deleted_at IS NULL ORDER BY n.ts DESC, n.id DESC "
      + "LIMIT " + limit + " OFFSET " + offset
    host.run([host.sqlite, "-json", host.dbPath, selectSql], (code, out) => {
      let rows = []
      if (code === 0 && out.trim().length > 0) {
        try {
          rows = JSON.parse(out)
        } catch (e) {
          rows = []
        }
      }
      const have = {}
      for (let i = 0; i < host.history.length; i++) {
        have[host.history[i].id] = true
      }
      const page = []
      for (let i = 0; i < rows.length; i++) {
        const r = rows[i]
        if (have[r.id]) {
          continue
        }
        page.push({
          id: r.id,
          ts: r.ts,
          appName: r.app_name || "",
          appIcon: r.app_icon || "",
          desktopEntry: r.desktop_entry || "",
          summary: r.summary || "",
          body: r.body || "",
          urgency: r.urgency,
          actions: host.parseActions(r.actions),
          transient: r.transient === 1,
          imageKind: r.image_kind || "",
          hasImage: (r.image_kind || "") !== ""
        })
      }
      if (!initial && host.history.length !== offset) {
        host.fetchPage(limit, initial, onDone)
        return
      }
      if (rows.length < limit) {
        host.exhausted = true
      }
      host.history = initial ? page : host.history.concat(page)
      if (initial) {
        host.ready = true
      }
      host.loadingMore = false
      if (onDone) {
        onDone()
      }
    })
  }

  function loadMore() {
    if (host.loadingMore || host.exhausted || !host.ready) {
      return
    }
    host.loadingMore = true
    host.fetchPage(host.pageSize, false)
  }

  function stageImage(src, dst) {
    if (host.queue.some(job => job.argv[0] === "cp" && job.argv[3] === dst)) {
      return
    }
    host.run(["cp", "-f", src, dst])
  }

  function saveAvatar(key, imagePath, stamp) {
    if (key === "" || imagePath === "") {
      return
    }
    const at = Math.round(stamp || Date.now())
    const avatarSql = "INSERT INTO avatars (key,image,updated_at) VALUES ("
      + host.sqlText(key) + "," + host.blobExpr(imagePath) + "," + at
      + ") ON CONFLICT(key) DO UPDATE SET image=excluded.image,"
      + "updated_at=excluded.updated_at "
      + "WHERE excluded.updated_at >= avatars.updated_at RETURNING updated_at"
    host.run([host.sqlite, host.dbPath, avatarSql], (code, out) => {
      Quickshell.execDetached(["rm", "-f", imagePath])
      if (code !== 0 || out.trim().length === 0) {
        return
      }
      const upd = Object.assign({}, host.avatarKeys)
      upd[key] = at
      host.avatarKeys = upd
      host.markAvatarHistory(key)
    })
  }

  function markAvatarHistory(key) {
    let changed = false
    const next = []
    for (let i = 0; i < host.history.length; i++) {
      const entry = host.history[i]
      if (host.chatKeyOf(entry) !== key || (entry.imageKind === "avatar" && entry.hasImage)) {
        next.push(entry)
        continue
      }
      changed = true
      next.push(Object.assign({}, entry, {
        imageKind: "avatar",
        hasImage: true
      }))
    }
    if (changed) {
      host.history = next
    }
  }

  function record(entry) {
    host.insertSeq += 1
    const seq = host.insertSeq
    const key = entry.avatarKey || ""

    const insertNotification = () => {
      const avatarReady = key !== "" && host.avatarKeys[key] !== undefined
      const img = avatarReady || !entry.imageTmp ? "NULL" : host.blobExpr(entry.imageTmp)
      const delCol = seq <= host.clearCutoffSeq ? ",deleted_at" : ""
      const delVal = seq <= host.clearCutoffSeq ? "," + host.clearStamp : ""
      const sql = "INSERT INTO notifications ("
        + "ts,app_name,app_icon,desktop_entry,summary,body,urgency,actions,"
        + "transient,image" + delCol + ") VALUES ("
        + Math.round(entry.ts) + ","
        + host.sqlText(entry.appName) + ","
        + host.sqlText(entry.appIcon) + ","
        + host.sqlText(entry.desktopEntry) + ","
        + host.sqlText(entry.summary) + ","
        + host.sqlText(entry.body) + ","
        + Math.round(entry.urgency === undefined ? 1 : entry.urgency) + ","
        + host.sqlText(JSON.stringify(entry.actions || [])) + ","
        + (entry.transient ? 1 : 0) + "," + img + delVal + ") RETURNING id"
      host.run([host.sqlite, "-json", host.dbPath, sql], (code, out) => {
        let id = 0
        if (code === 0 && out.trim().length > 0) {
          try {
            id = JSON.parse(out)[0].id
          } catch (e) {}
        }
        if (entry.imageTmp) {
          Quickshell.execDetached(["rm", "-f", entry.imageTmp])
        }
        if (seq <= host.clearCutoffSeq) {
          return
        }
        if (code !== 0 || id <= 0) {
          host.lastError = "notification insert failed (" + code + ") " + out.trim()
          return
        }
        host.history = [
          {
            id: id,
            ts: entry.ts,
            appName: entry.appName || "",
            appIcon: entry.appIcon || "",
            desktopEntry: entry.desktopEntry || "",
            summary: entry.summary || "",
            body: entry.body || "",
            urgency: entry.urgency === undefined ? 1 : entry.urgency,
            actions: entry.actions || [],
            transient: entry.transient === true,
            imageKind: avatarReady ? "avatar" : (entry.imageTmp ? "image" : ""),
            hasImage: avatarReady || (entry.imageTmp !== "" && entry.imageTmp !== undefined)
          }
        ].concat(host.history)
      })
    }

    insertNotification()
  }

  function removeEntry(id) {
    const sql = "UPDATE notifications SET deleted_at=strftime('%s','now') WHERE id=" + id
    host.run([host.sqlite, host.dbPath, sql])
    const gone = host.history.find(x => x.id === id)
    host.history = host.history.filter(x => x.id !== id)
    host.forgetImage(id)
    if (gone && gone.ts > host.lastSeen && host.unreadCount > 0) {
      host.unreadCount -= 1
    }
  }

  function runRaw(sql) {
    host.run([host.sqlite, "-json", host.dbPath, sql], (code, out) => {
      host.rawCode = code
      host.lastRaw = out
      host.rawSeq += 1
    })
  }
}
