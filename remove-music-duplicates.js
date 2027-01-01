// remove-music-duplicates.js — plan (and optionally apply) duplicate removal in Music.app.
//
// Driven by remove-music-duplicates.sh. The keep order is data: remove-music-duplicates.yaml, passed in
// as JSON (the wrapper converts it with yq). Run directly:
//   osascript -l JavaScript remove-music-duplicates.js report   rules.json out.csv [limit] [spot] [artist] [album]
//   osascript -l JavaScript remove-music-duplicates.js apply    rules.json out.csv [limit] [spot] [artist] [album] [unmatchedFile] [verify 1|0]
//   osascript -l JavaScript remove-music-duplicates.js kinds    rules.json out.csv   # every kind and cloud status, and its rule
//   osascript -l JavaScript remove-music-duplicates.js selftest rules.json   # no Music.app needed
//
// Duplicate = same name + artist + album (case/space-insensitive), durations within
// duration_tolerance_s. One eligible track per group is KEEP, the others eligible are DELETE;
// anything not eligible to be relied on (cloud-only, copy protected) is LEAVE and never touched.
// Rules, ranking and tie-breaks all come from the config; nothing is hardcoded here.

ObjC.import('Foundation');

function norm(s) { return String(s || '').toLowerCase().replace(/\s+/g, ' ').trim(); }
// a single or EP is the same release as the album it came from: "Song - Single" matches "Song"
// (album_suffix in the rules table sets the pattern)
var ALBUM_SUFFIX = /\s+-\s+(single|ep)$/i;
function csvCell(v) { return '"' + String(v).replace(/"/g, '""') + '"'; }

function loadConfig(path) {
  var s = $.NSString.stringWithContentsOfFileEncodingError(path, $.NSUTF8StringEncoding, null);
  if (!s) throw new Error('cannot read rules: ' + path);
  var cfg = JSON.parse(ObjC.unwrap(s));
  if (cfg.album_suffix) ALBUM_SUFFIX = new RegExp(cfg.album_suffix, 'i');
  if (!cfg.rules || !cfg.rules.length) throw new Error('no rules in ' + path);
  cfg.rules.forEach(function (r) {
    r._kind = r.kind ? new RegExp(r.kind, 'i') : null;
    r._cloud = r.cloud ? new RegExp(r.cloud, 'i') : null;
  });
  return cfg;
}

// first rule whose patterns all match; a config with no catch-all protects the rest.
// delete_if_identical: a protected track that is still deleted when an identical normal track exists (see plan)
// delete_if_covered: a protected dead entry (Apple no longer serves it) that is deleted when another copy of the song plays
function classify(t, cfg) {
  for (var i = 0; i < cfg.rules.length; i++) {
    var r = cfg.rules[i];
    if (r._kind && !r._kind.test(String(t.kind || ''))) continue;
    if (r._cloud && !r._cloud.test(String(t.cloud || ''))) continue;
    if (r.local !== undefined && t.local !== r.local) continue;   // local: false matches only a track known to have no file
    return { protect: !!r.protect, rank: r.rank === undefined ? 9 : r.rank, cls: r.name, why: r.why || '',
             ifIdentical: !!r.delete_if_identical, ifCovered: !!r.delete_if_covered };
  }
  // no rule matched: never touched, but reported so the table can be extended
  return { protect: true, rank: 9, cls: UNMATCHED, why: 'no rule matches this kind and cloud status', ifIdentical: false, ifCovered: false };
}

var UNMATCHED = 'UNMATCHED';

// AAC needs fewer bits than MP3 for the same sound: an AAC at b kbps counts as an MP3 at b / aac_efficiency
function isAac(t, cfg) { return new RegExp((cfg.quality || {}).aac_kind || 'AAC', 'i').test(String(t.kind || '')); }
function mp3Equivalent(t, cfg) {
  var e = (cfg.quality || {}).aac_efficiency || 1;
  return isAac(t, cfg) ? t.bitRate / e : t.bitRate;
}

// When a group holds both codecs, the one with the better usable copy goes first (AAC wins a tie).
// A matched AAC (cloud status per cfg.quality.matched_cloud) always goes first: Apple delivers matched
// songs as 256 kbps iTunes Plus from its own master and never compares them with your file's bit rate.
function aacFirst(cluster, cfg) {
  var aac = -1, other = -1, q0 = cfg.quality || {};
  var matched = q0.matched_cloud ? new RegExp(q0.matched_cloud, 'i') : null;
  cluster.forEach(function (t) {
    if (!eligible(t, cfg)) return;
    if (matched && isAac(t, cfg) && matched.test(String(t.cloud || ''))) aac = Math.max(aac, q0.matched_as_mp3_kbps || Infinity);
    var q = mp3Equivalent(t, cfg);
    if (isAac(t, cfg)) aac = Math.max(aac, q); else other = Math.max(other, q);
  });
  return aac >= other;
}

function compareBy(cfg, cluster) {
  var first = aacFirst(cluster, cfg);
  return function (a, b) {
    var d = (isAac(a, cfg) === first ? 0 : 1) - (isAac(b, cfg) === first ? 0 : 1);
    if (d) return d;
    d = a._c.rank - b._c.rank;
    if (d) return d;
    var tb = cfg.tiebreak || [];
    for (var i = 0; i < tb.length; i++) {
      var f = tb[i].field, x = a[f], y = b[f];
      if (f === 'added') { x = new Date(x); y = new Date(y); }
      d = tb[i].order === 'desc' ? y - x : x - y;
      if (d) return d;
    }
    return 0;
  };
}

// A keeper must be safe to rely on: per cfg.keeper, a file on disk or (unless local files are
// required) a copy held in the cloud, and an extension that is not copy protected. Tracks that fail are left alone, never deleted.
function eligible(t, cfg) {
  var k = cfg.keeper || {};
  // a cloud copy Apple no longer serves, or an unchecked track, is greyed out and will not play
  if (k.unavailable_cloud && new RegExp(k.unavailable_cloud, 'i').test(String(t.cloud || ''))) return false;
  if (k.require_enabled && t.enabled === false) return false;
  if (t.local !== true) {
    // no file on disk: fine only if the cloud holds the copy and local files are not required
    if (k.require_local_file) return false;
    if (!new RegExp(k.cloud_copy || '^(matched|uploaded)$', 'i').test(String(t.cloud || ''))) return false;
  }
  // a file on disk must have an extension on the unlocked list (m4p is not on it)
  var ok = (k.unlocked_extensions || []).map(function (e) { return String(e).toLowerCase(); });
  if (t.local === true && ok.length && ok.indexOf(String(t.ext || '').toLowerCase()) < 0) return false;
  return true;
}

// A dead entry: no file on disk and no copy in the cloud (cloud status per cfg.keeper.ghost_cloud).
// It can never be a keeper, but it is safe to delete once a usable keeper exists in its group.
function ghost(t, cfg) {
  var k = cfg.keeper || {};
  return !!k.ghost_cloud && t.local === false && new RegExp(k.ghost_cloud, 'i').test(String(t.cloud || ''));
}

function groupKey(t) { return norm(t.name) + '|' + norm(t.artist) + '|' + albumKey(t); }
function songKey(t) { return norm(t.name) + '|' + norm(t.artist); }
// the album as a person reads it: "The Joshua Tree" and "Joshua Tree" are one record
function albumKey(t) { return norm(t.album).replace(ALBUM_SUFFIX, '').replace(/^the /, ''); }

// the tracks that sit in a possible duplicate group: the only ones worth a file lookup
function candidates(tracks, cfg) {
  var groups = {}, pending = {}, dead = {}, out = [];
  tracks.forEach(function (t) {
    t._c = classify(t, cfg);
    if (t._c.ifCovered) dead[songKey(t)] = true;
    if (identicalOnly(t)) { pending[groupKey(t)] = true; out.push(t); return; }   // its own file lookup too
    if (t._c.protect) return;
    (groups[groupKey(t)] = groups[groupKey(t)] || []).push(t);
  });
  Object.keys(groups).forEach(function (k) { if (groups[k].length > 1 || pending[k]) out = out.concat(groups[k]); });
  // a dead entry and every other copy of its song need a file lookup, whatever album they are on
  var seen = {};
  out.forEach(function (t) { seen[t.id] = true; });
  tracks.forEach(function (t) { if (!seen[t.id] && dead[songKey(t)]) { seen[t.id] = true; out.push(t); } });
  return out;
}

// a protected entry that is deleted only when an identical normal track exists, and that can be compared (it has a name)
function identicalOnly(t) { return t._c.protect && t._c.ifIdentical && norm(t.name) !== ''; }

// tracks: [{id,name,artist,album,duration,bitRate,plays,added,kind,cloud,local,ext}]
// -> {rows: [header, ...], losers: [id, ...], groups: [[track, ...], ...]}
function plan(tracks, cfg) {
  var groups = {}, unresolved = [], delisted = [];
  tracks.forEach(function (t) {
    t._c = classify(t, cfg);
    if (t._c.protect && t._c.ifIdentical) unresolved.push(t);
    if (t._c.ifCovered) delisted.push(t);
    if (t._c.protect) return;
    (groups[groupKey(t)] = groups[groupKey(t)] || []).push(t);
  });

  var rows = [['action', 'class', 'cloud', 'kind', 'local', 'ext', 'name', 'artist', 'album',
               'duration', 'bitrate', 'plays', 'added', 'id', 'group', 'note']];
  var losers = [], keeperOf = {}, found = [];
  Object.keys(groups).forEach(function (k) {
    var g = groups[k];
    if (g.length < 2) return;
    g.sort(function (a, b) { return a.duration - b.duration; });
    var clusters = [], cur = [g[0]];
    clusters.push(cur);
    for (var j = 1; j < g.length; j++) {
      if (g[j].duration - cur[0].duration <= (cfg.duration_tolerance_s || 0)) cur.push(g[j]);
      else { cur = [g[j]]; clusters.push(cur); }
    }
    clusters.forEach(function (c) {
      if (c.length < 2) return;
      c.sort(compareBy(cfg, c));
      var keeper = null;
      c.forEach(function (t) { if (!keeper && eligible(t, cfg)) keeper = t; });
      var hasDelete = false;
      c.forEach(function (t) {
        t._a = t === keeper ? 'KEEP' : (keeper && (eligible(t, cfg) || ghost(t, cfg)) ? 'DELETE' : 'LEAVE');
        if (t._a === 'DELETE') { hasDelete = true; losers.push(t.id); keeperOf[t.id] = keeper; }
      });
      if (keeper) { c.splice(c.indexOf(keeper), 1); c.unshift(keeper); }   // a ghost can sort ahead of the keeper: list KEEP first
      if (hasDelete) found.push(c);
      var gi = hasDelete ? found.length : '';
      c.forEach(function (t) {
        var added = t.added ? new Date(t.added).toISOString().slice(0, 10) : '';
        rows.push([t._a, t._c.cls, t.cloud, t.kind, t.local ? 'yes' : 'no', t.ext || '', t.name,
                   t.artist, t.album, Math.round(t.duration), t.bitRate, t.plays, added, t.id, gi, '']);
      });
    });
  });
  var ctx = rowWriter(rows, losers, keeperOf, found);
  var warnings = planUnresolved(unresolved, groups, cfg, ctx);
  var dead = planDelisted(delisted, tracks, cfg, ctx);
  return { rows: rows, losers: losers, keeperOf: keeperOf, groups: found, warnings: warnings, dead: dead,
           unmatched: unmatchedPairs(tracks, cfg) };
}

// the CSV rows and the delete list that the special-case plans below add to
function rowWriter(rows, losers, keeperOf, found) {
  var listed = {};
  rows.slice(1).forEach(function (r) { listed[r[13]] = true; });
  return {
    losers: losers, keeperOf: keeperOf, found: found, listed: listed,
    row: function (t, action, gi, note) {
      var added = t.added ? new Date(t.added).toISOString().slice(0, 10) : '';
      rows.push([action, t._c.cls, t.cloud, t.kind, t.local ? 'yes' : 'no', t.ext || '', t.name, t.artist, t.album,
                 Math.round(t.duration), t.bitRate, t.plays, added, t.id, gi, note || '']);
      listed[t.id] = true;
    },
    // a group of one keeper and the entries deleted for it
    group: function (keeper, dups, action) {
      var ctx = this;
      keeper._a = keeper._a || 'KEEP';
      ctx.found.push([keeper].concat(dups));
      var gi = ctx.found.length;
      if (!ctx.listed[keeper.id]) ctx.row(keeper, 'KEEP', gi);
      dups.forEach(function (t) { t._a = 'DELETE'; ctx.losers.push(t.id); ctx.keeperOf[t.id] = keeper; ctx.row(t, action, gi); });
    }
  };
}

// An unresolved entry (Music has not loaded its details) is deleted when a normal, playable track has the
// same name, artist and album, and the entry has no file of its own. Otherwise it is left alone and
// reported as a WARN row. Returns the warnings. plans/2026-12-27-music-dedupe-unresolved-entries.md
function planUnresolved(unresolved, groups, cfg, ctx) {
  var byKey = {}, warnings = [];
  unresolved.forEach(function (t) {
    var key = groupKey(t), why = '';
    var pool = (groups[key] || []).filter(function (m) { return m._a !== 'DELETE' && eligible(m, cfg); });
    if (norm(t.name) === '') why = 'no name, so nothing to compare';
    else if (t.local === true) why = 'has a file on disk';
    else if (!pool.length) why = 'no identical playable track';
    if (why) { t._a = 'WARN'; warnings.push({ id: t.id, cloud: t.cloud, name: t.name, album: t.album, why: why, t: t }); return; }
    pool.sort(compareBy(cfg, pool));
    (byKey[key] = byKey[key] || { keeper: pool[0], dups: [] }).dups.push(t);
  });
  Object.keys(byKey).forEach(function (k) { ctx.group(byKey[k].keeper, byKey[k].dups, 'DELETE'); });
  warnings.forEach(function (w) { ctx.row(w.t, 'WARN', '', w.why); });
  return warnings;
}

// A copy that plays, for a dead entry: not itself dead or unresolved, not greyed out, and either a file on
// disk with an unlocked extension or a cloud status that keeper.dead_cover_cloud lists.
function covers(c, cfg) {
  var k = cfg.keeper || {};
  if (c._c && (c._c.ifCovered || c._c.ifIdentical)) return false;
  if (c._a === 'DELETE' || c.enabled === false) return false;
  if (k.unavailable_cloud && new RegExp(k.unavailable_cloud, 'i').test(String(c.cloud || ''))) return false;
  if (c.local === true) {
    var ok = (k.unlocked_extensions || []).map(function (e) { return String(e).toLowerCase(); });
    return !ok.length || ok.indexOf(String(c.ext || '').toLowerCase()) >= 0;
  }
  return new RegExp(k.dead_cover_cloud, 'i').test(String(c.cloud || ''));
}

// A dead entry ("no longer available": Apple retired the catalog entry the library pointed at) plays
// nothing. It is deleted when another copy of the same song plays and sits on the same album (a leading
// "The" ignored). A copy only on another album is a WARN row that names it; no copy at all is a GONE row.
// Neither is deleted. Returns the counts {deleted, other, gone}. plans/2026-12-28-music-dedupe-delisted.md
function planDelisted(delisted, tracks, cfg, ctx) {
  var bySong = {}, byKey = {}, n = { deleted: 0, other: 0, gone: 0 };
  tracks.forEach(function (t) { (bySong[songKey(t)] = bySong[songKey(t)] || []).push(t); });
  var rest = [];
  delisted.forEach(function (t) {
    var pool = (bySong[songKey(t)] || []).filter(function (c) { return c !== t && covers(c, cfg); });
    var same = pool.filter(function (c) { return albumKey(c) === albumKey(t); });
    if (t.local === true) { t._a = 'WARN'; rest.push([t, 'WARN', 'has a file on disk']); return; }
    if (same.length) {
      same.sort(compareBy(cfg, same));
      (byKey[songKey(t) + '|' + albumKey(t)] = byKey[songKey(t) + '|' + albumKey(t)] || { keeper: same[0], dups: [] }).dups.push(t);
    } else if (pool.length) {
      t._a = 'WARN'; rest.push([t, 'WARN', 'only copy is on "' + pool[0].album + '" (id ' + pool[0].id + ', ' + pool[0].cloud + ')']);
    } else { t._a = 'GONE'; rest.push([t, 'GONE', 'no other copy of this song']); }
  });
  Object.keys(byKey).forEach(function (k) { ctx.group(byKey[k].keeper, byKey[k].dups, 'DELETE'); n.deleted += byKey[k].dups.length; });
  rest.forEach(function (r) {
    ctx.row(r[0], r[1], '', r[2]);
    if (r[1] === 'GONE') n.gone++; else if (r[2].indexOf('only copy') === 0) n.other++;
  });
  return n;
}

// n random duplicate groups, KEEP first, so a human can check them in Music.app
function spotCheck(groups, n) {
  var pool = groups.slice(), pick = [];
  while (pick.length < n && pool.length) pick.push(pool.splice(Math.floor(Math.random() * pool.length), 1)[0]);
  return pick.map(function (c) {
    return c.map(function (t) {
      return (t._a + '      ').slice(0, 7) + '[' + t._c.cls + (t.local ? ', local' : ', cloud-only') + (t.ext ? ' .' + t.ext : '') + '] ' + t.name + ' | ' + t.artist + ' | ' + t.album +
             ' | ' + t.kind + ' | ' + t.cloud + ' | ' + t.bitRate + ' kbps | ' + Math.round(t.duration) + ' s | id ' + t.id;
    }).join('\n');
  });
}

// every kind + cloud status in the library with the rule it reaches, as CSV rows [header, ...]
function kindsTable(tracks, cfg) {
  var seen = {}, order = [];
  tracks.forEach(function (t) {
    var key = (t.kind || '') + '\u0000' + (t.cloud || '');
    if (!seen[key]) { seen[key] = { kind: t.kind || '', cloud: t.cloud || '', n: 0, c: classify(t, cfg) }; order.push(key); }
    seen[key].n++;
  });
  var rows = order.map(function (k) { return seen[k]; }).sort(function (a, b) {
    return (a.c.cls === UNMATCHED ? 0 : 1) - (b.c.cls === UNMATCHED ? 0 : 1) || b.n - a.n;
  });
  return [['rule', 'state', 'why', 'kind', 'cloud', 'tracks']].concat(rows.map(function (r) {
    return [r.c.cls, r.c.cls === UNMATCHED ? 'UNMATCHED' : (r.c.protect ? 'protect' : 'dedupe'), r.c.why, r.kind, r.cloud, r.n];
  }));
}

// kind + cloud pairs no rule matches, with track counts
function unmatchedPairs(tracks, cfg) {
  return kindsTable(tracks, cfg).slice(1).filter(function (r) { return r[1] === 'UNMATCHED'; });
}

function readTracks(lib) {
  var tr = lib.tracks;                     // includes cloud-only entries
  var f = {
    id: tr.id(), name: tr.name(), artist: tr.artist(), album: tr.album(),
    duration: tr.duration(), bitRate: tr.bitRate(), plays: tr.playedCount(),
    added: tr.dateAdded(), kind: tr.kind(), cloud: tr.cloudStatus(), enabled: tr.enabled()
  };
  return f.id.map(function (_, i) {
    return { id: f.id[i], name: f.name[i], artist: f.artist[i], album: f.album[i],
             duration: f.duration[i] || 0, bitRate: f.bitRate[i] || 0, plays: f.plays[i] || 0,
             added: f.added[i], kind: f.kind[i], cloud: f.cloud[i], enabled: f.enabled[i] };
  });
}

function kindsReport(cfg, out) {
  var tracks = readTracks(Application('Music').libraryPlaylists.at(0));
  var rows = kindsTable(tracks, cfg);
  $(rows.map(function (r) { return r.map(csvCell).join(','); }).join('\n') + '\n')
    .writeToFileAtomicallyEncodingError(out, true, $.NSUTF8StringEncoding, null);
  return unmatchedMessage(tracks.length + ' tracks, ' + (rows.length - 1) + ' kind/cloud combinations', unmatchedPairs(tracks, cfg));
}

// unresolved entries left alone because no identical normal track exists (WARN rows in the CSV)
function warningMessage(warnings) {
  if (!warnings.length) return '';
  return '\n' + warnings.length + ' unresolved entries left alone, no identical normal track (WARN rows in the CSV): ' +
         warnings.slice(0, 10).map(function (w) { return 'id ' + w.id + ' ' + JSON.stringify(w.name || '') + ' (' + w.why + ')'; }).join('; ') +
         (warnings.length > 10 ? '; and ' + (warnings.length - 10) + ' more' : '');
}

// dead ("no longer available") entries: how many go, and how many stay for want of a copy on the same album
function deadMessage(d) {
  if (!d.deleted && !d.other && !d.gone) return '';
  return '\n' + (d.deleted + d.other + d.gone) + ' no-longer-available entries: ' + d.deleted + ' marked DELETE (a copy plays on the same album), ' +
         d.other + ' kept (WARN rows: the only copy is on another album), ' + d.gone + ' kept (GONE rows: no other copy of the song)';
}

function unmatchedMessage(msg, pairs) {
  if (!pairs.length) return msg;
  var n = pairs.reduce(function (a, r) { return a + r[5]; }, 0);
  return msg + '\n' + n + ' UNMATCHED tracks (skipped, never touched; add a rule to the table): ' +
         pairs.map(function (r) { return JSON.stringify(r[3]) + ' / ' + JSON.stringify(r[4]) + ' x' + r[5]; }).join('; ');
}

function selftest(cfg) {
  function D(id, o) { return T(id, 'Apple Music AAC audio file', 'no longer available', Object.assign({ local: false, ext: '' }, o || {})); }
  function U(id, o) { return T(id, '', 'matched', Object.assign({ duration: 0, bitRate: 0, local: false, ext: '' }, o || {})); }
  function T(id, kind, cloud, o) {
    return Object.assign({ id: id, name: 'Song', artist: 'A', album: 'B', duration: 200,
                           bitRate: 256, plays: 0, added: '2020-01-01', kind: kind, cloud: cloud, local: true, ext: 'mp3' }, o || {});
  }
  var r = plan([
    T(1, 'MPEG audio file', 'unknown', { bitRate: 320 }),
    T(2, 'MPEG audio file', 'uploaded', { bitRate: 128 }),
    T(3, 'Matched AAC audio file', 'matched'),
    T(4, 'MPEG audio file', 'uploaded', { duration: 300 }),            // different length: not a dup
    T(5, 'Purchased AAC audio file', 'purchased'),                     // purchased, local file: an owned AAC like any other
    T(6, 'MPEG audio file', 'uploaded', { name: 'Other' }),            // singleton
    T(7, 'MPEG audio file', 'uploaded', { bitRate: 128, plays: 5 }),   // same rank/bitrate as #2 -> plays decide
    T(8, 'AAC audio file', 'uploaded'),                                // uploaded AAC: never considered
    T(10, 'AAC audio file', 'matched', { name: 'Cloudy', local: false, ext: '' }),      // cloud-only AAC: never the keeper
    T(11, 'MPEG audio file', 'uploaded', { name: 'Cloudy', bitRate: 320 }),            // so the local MP3 stays
    T(12, 'AAC audio file', 'matched', { name: 'Locked', ext: 'm4p' }),                 // copy-protected: never the keeper
    T(13, 'MPEG audio file', 'uploaded', { name: 'Locked', bitRate: 320 }),
    T(14, 'MPEG-4 audio file', 'matched', { name: 'Mpeg4', local: false, ext: '' }),   // Matched AAC under the MPEG-4 label
    T(15, 'MPEG audio file', 'uploaded', { name: 'Mpeg4', bitRate: 320 }),
    T(16, 'AAC audio file', 'matched', { name: 'M4a', ext: 'm4a' }),                   // local .m4a is unlocked: may be the keeper
    T(17, 'MPEG audio file', 'uploaded', { name: 'M4a', bitRate: 320 }),
    T(20, 'AAC audio file', 'matched', { name: 'Off', ext: 'm4a', enabled: false }),    // unchecked: greyed out, never the keeper
    T(21, 'MPEG audio file', 'uploaded', { name: 'Off', bitRate: 320 }),
    T(22, 'MPEG audio file', 'unknown', { name: 'Ghost', local: false, ext: '' }),    // dead entry: no file, no cloud copy
    T(23, 'MPEG audio file', 'unknown', { name: 'Ghost' }),                           // the real MP3 is kept, the ghost deleted
    T(24, 'AAC audio file', 'unknown', { name: 'Wait', bitRate: 128, ext: 'm4a' }),   // local-only AAC goes ...
    T(25, 'AAC audio file', 'matched', { name: 'Wait', ext: 'm4a' }),                // ... when a matched AAC exists
    T(26, 'Purchased AAC audio file', 'unknown', { name: 'Buy', ext: 'm4a' }),       // purchased, local file: an owned AAC like any other
    T(27, 'AAC audio file', 'matched', { name: 'Buy', ext: 'm4a' }),
    T(30, 'HLS media', 'matched', { name: 'Stream', local: false, ext: '' }),         // streamed package: protected, never grouped
    T(31, 'MPEG audio file', 'uploaded', { name: 'Stream', bitRate: 320 }),
    T(32, 'AIFF audio file', 'unknown', { name: 'Lossless', ext: 'aif', bitRate: 1411 }),   // owned lossless: wins over MP3 33
    T(33, 'MPEG audio file', 'uploaded', { name: 'Lossless', bitRate: 320 }),
    T(34, 'AAC audio file', 'uploaded', { name: 'Low', ext: 'm4a', bitRate: 128 }),     // 128 AAC = 183 as MP3: the 320 MP3 is better
    T(35, 'MPEG audio file', 'uploaded', { name: 'Low', bitRate: 320 }),
    T(36, 'AAC audio file', 'uploaded', { name: 'Mid', ext: 'm4a', bitRate: 192 }),     // 192 AAC = 274 as MP3: beats a 256 MP3
    T(37, 'MPEG audio file', 'uploaded', { name: 'Mid', bitRate: 256 }),
    T(39, 'AAC audio file', 'matched', { name: 'Apple', ext: 'm4a', bitRate: 256 }),   // matched AAC beats any MP3, even 384 (256/0.7 = 366)
    T(40, 'MPEG audio file', 'uploaded', { name: 'Apple', bitRate: 384 }),
    T(41, 'AAC audio file', 'uploaded', { name: 'Own', ext: 'm4a', bitRate: 256 }),    // uploaded AAC keeps its own bit rate: 366 loses to 384
    T(42, 'MPEG audio file', 'uploaded', { name: 'Own', bitRate: 384 }),
    T(43, 'Purchased AAC audio file', 'unknown', { name: 'Bought', ext: 'm4a', bitRate: 256 }),  // purchased local .m4a: owned and unlocked, is deduplicated like any AAC
    T(44, 'MPEG audio file', 'uploaded', { name: 'Bought', bitRate: 256 }),           // 256 AAC (366) beats 256 MP3
    T(45, 'Purchased AAC audio file', 'purchased', { name: 'Bought2', local: false, ext: '' }), // cloud-only purchase: cannot be kept, never deleted
    T(46, 'MPEG audio file', 'uploaded', { name: 'Bought2', bitRate: 320 }),          // the MP3 is kept, 45 is left alone
    T(47, 'Purchased AAC audio file', 'unknown', { name: 'Bought3', ext: 'm4p' }),     // locked .m4p: never the keeper, never deleted
    T(48, 'MPEG audio file', 'uploaded', { name: 'Bought3', bitRate: 320 }),
    T(49, 'AIFF audio file', 'unknown', { name: 'Lossless2', ext: 'aiff', bitRate: 1411 }), // owned lossless: goes first
    T(50, 'AAC audio file', 'matched', { name: 'Lossless2', local: false, ext: '' }),       // so the lossy copy goes
    T(38, 'Mystery audio', 'matched', { name: 'Mystery' }),                              // no rule: UNMATCHED, never touched
    T(18, 'AAC audio file', 'matched', { name: 'Odd', ext: 'xyz' }),                   // extension not on the unlocked list
    T(19, 'MPEG audio file', 'uploaded', { name: 'Odd', bitRate: 320 }),
    U(60, { name: 'Blank' }),                                                            // unresolved with an identical normal track: deleted
    T(61, 'MPEG audio file', 'uploaded', { name: 'Blank' }),
    U(62, { name: 'Alone' }),                                                            // unresolved with no identical track: warned, kept
    U(63, { name: 'Grey' }),                                                             // the only identical track is greyed out: warned, kept
    T(64, 'MPEG audio file', 'uploaded', { name: 'Grey', enabled: false }),
    U(65, { name: 'HasFile', local: true, ext: 'mp3' }),                                 // has a file of its own: never deleted
    T(66, 'MPEG audio file', 'uploaded', { name: 'HasFile' }),
    U(67, { name: '', artist: '', album: '' }),                                          // no name: nothing to compare, warned
    U(68, { name: 'Away', album: 'Elsewhere' }),                                        // copy only on another album: warned
    T(69, 'MPEG audio file', 'uploaded', { name: 'Away' }),
    U(70, { name: 'Twice' }),                                                            // two unresolved copies of one track: both go
    U(71, { name: 'Twice' }),
    T(72, 'MPEG audio file', 'uploaded', { name: 'Twice' }),
    U(73, { name: 'Dup' }),                                                              // identical track is a kept member of a normal group
    T(74, 'MPEG audio file', 'uploaded', { name: 'Dup', bitRate: 320 }),
    T(75, 'MPEG audio file', 'uploaded', { name: 'Dup', bitRate: 128 }),
    D(80, { name: 'Gone1' }),                                                            // dead entry, same song playable on the same album: deleted
    T(81, 'MPEG audio file', 'uploaded', { name: 'Gone1' }),
    D(82, { name: 'Gone2', album: 'The Record' }),                                       // "The" is ignored when matching albums: deleted
    T(83, 'MPEG audio file', 'matched', { name: 'Gone2', album: 'Record' }),
    D(84, { name: 'Gone3' }),                                                            // only copy is on another album: warned, kept
    T(85, 'MPEG audio file', 'uploaded', { name: 'Gone3', album: 'Compilation' }),
    D(86, { name: 'Gone4' }),                                                            // no other copy at all: GONE, kept
    D(87, { name: 'Gone5' }),                                                            // only other copy is also dead: GONE, kept
    D(88, { name: 'Gone5' }),
    D(89, { name: 'Gone6' }),                                                            // only other copy is greyed out: GONE, kept
    T(90, 'MPEG audio file', 'uploaded', { name: 'Gone6', enabled: false }),
    D(91, { name: 'Gone7' }),                                                            // the copy is a subscription track that plays now: deleted
    T(92, 'Apple Music AAC audio file', 'subscription', { name: 'Gone7' }),
    D(93, { name: 'Gone8', local: true, ext: 'mp3' }),                                   // has a file of its own: warned, kept
    T(94, 'MPEG audio file', 'uploaded', { name: 'Gone8' }),
    T(100, 'MPEG audio file', 'uploaded', { name: 'Zed', album: 'Zed - Single', bitRate: 320 }),   // a single is its album
    T(101, 'MPEG audio file', 'uploaded', { name: 'Zed', album: 'Zed', bitRate: 128 }),
    T(102, 'MPEG audio file', 'uploaded', { name: 'Zed', album: 'Zed Live', bitRate: 128 }),      // another record: kept
  ], cfg);
  var spot = spotCheck(r.groups, 5);
  return JSON.stringify({ unmatched: r.unmatched, keep: r.rows.filter(function (x) { return x[0] === 'KEEP'; }).map(function (x) { return x[13]; }).sort(function (a, b) { return a - b; }),
                          ghosts: r.rows.filter(function (x) { return x[1] === 'ghost'; }).map(function (x) { return x[13]; }).sort(function (a, b) { return a - b; }),
                          dead: r.dead,
                          warns: r.warnings.map(function (w) { return w.id; }).sort(function (a, b) { return a - b; }),
                          apply: applySelftest(cfg),
                          losers: r.losers.sort(function (a, b) { return a - b; }), groups: r.groups.length, spot: spot.length,
                          spotKeepsFirst: spot.every(function (g) { return g.indexOf('KEEP') === 0; }) });
}

// Read the library (optionally filtered) and plan it. A group is keyed by name, artist and album,
// so filtering here keeps groups whole.
function scan(lib, cfg, onlyArtist, onlyAlbum) {
  var tracks = readTracks(lib);
  if (onlyArtist || onlyAlbum) {
    tracks = tracks.filter(function (t) {
      return (!onlyArtist || String(t.artist).toLowerCase().indexOf(onlyArtist) >= 0) &&
             (!onlyAlbum || String(t.album).toLowerCase().indexOf(onlyAlbum) >= 0);
    });
  }
  var k = cfg.keeper || {};
  if (k.require_local_file || k.cloud_copy || (k.unlocked_extensions || []).length) {
    candidates(tracks, cfg).forEach(function (t) {
      try {
        var m = /\.([^.\/]+)$/.exec(String(lib.tracks.byId(t.id).location()));
        t.local = true; t.ext = m ? m[1].toLowerCase() : '';
      } catch (e) { t.local = false; t.ext = ''; }   // cloud-only: no file to read
    });
  }
  return { tracks: tracks, p: plan(tracks, cfg) };
}

// Post-delete check, from a fresh read of the library: every keeper in the log is still there,
// and the duplicate groups left are only the ones the limit (or a stop on failure) left undeleted.
function verify(lib, cfg, onlyArtist, onlyAlbum, keptIds, expectedLeft) {
  var again = scan(lib, cfg, onlyArtist, onlyAlbum), ids = {}, kept = {}, missing = [];
  again.tracks.forEach(function (t) { ids[t.id] = true; });
  keptIds.forEach(function (id) { kept[id] = true; });
  Object.keys(kept).forEach(function (id) { if (!ids[id]) missing.push(id); });
  var total = Object.keys(kept).length, left = again.p.losers.length;
  var ok = !missing.length && left <= expectedLeft;
  return (ok ? 'VERIFY OK' : 'VERIFY FAILED') + ': ' + again.tracks.length + ' tracks, ' +
         again.p.groups.length + ' duplicate groups, ' + left + ' still marked DELETE (expected at most ' +
         expectedLeft + '), ' + (total - missing.length) + ' of ' + total + ' keepers present' +
         (missing.length ? '; missing ids ' + missing.join(' ') : '');
}

// Delete the losers, at most `limit` of them. Per track: (1) the keeper must still be in the library,
// (2) the keeper must still be usable, (3) trash the file and delete the entry, (4) the entry must be
// gone and the keeper present. A keeper that is no longer usable is found before anything changes, so
// that row is logged as skipped and the run goes on; it does not count against the limit. Any failure
// after a change has started stops the run so it can be inspected. `waits` is how many half-seconds to
// wait for a cloud-only entry to leave the library. The log holds id, status, path, name, keeper id and
// the keeper's kind and cloud status.
function applyLosers(Music, lib, p, cfg, limit, waits) {
  var log = ['id,status,path,name,keeper,keeper_kind,keeper_cloud'], done = 0, skipped = 0, keptIds = [];
  var inLib = function (id) { return lib.tracks.whose({ id: id }).length > 0; };
  for (var j = 0; j < p.losers.length && done < limit; j++) {
    var id = p.losers[j], kp = p.keeperOf[id], ref = lib.tracks.byId(id), where = '', title = '', st, skip = false;
    try { where = String(ref.location()); } catch (e) { where = 'cloud-only'; }
    try { title = String(ref.name()); } catch (e) { title = ''; }
    try {
      if (!inLib(kp.id)) throw new Error('keeper ' + kp.id + ' missing before delete');
      // the keeper's state can change after the plan was made: re-read it, and skip the row if it is greyed out now
      var kref = lib.tracks.byId(kp.id), kcloud = String(kref.cloudStatus());
      if (!eligible(Object.assign({}, kp, { cloud: kcloud, enabled: kref.enabled() }), cfg)) {
        skip = true;
        throw new Error('keeper ' + kp.id + ' is no longer usable (cloud status ' + kcloud + ')');
      }
      // trash the file ourselves (recoverable) so Music has no "move to Trash?" prompt to ask
      if (where !== 'cloud-only' && !$.NSFileManager.defaultManager.trashItemAtURLResultingItemURLError(
            $.NSURL.fileURLWithPath(where.replace(/^file:\/\//, '')), null, $()))
        throw new Error('could not trash file');
      Music.delete(ref);
      // cloud-only entries leave the library a moment after the call returns: wait before failing
      for (var w = 0; w < waits && inLib(id); w++) delay(0.5);
      if (inLib(id)) throw new Error('entry still present after delete');
      if (!inLib(kp.id)) throw new Error('keeper ' + kp.id + ' missing after delete');
      done++; keptIds.push(kp.id); st = 'deleted';
    } catch (e) { st = (skip ? 'skipped: ' : 'failed: ') + e.message; }
    log.push([id, st, where, title, kp.id, kp.kind, kp.cloud].map(csvCell).join(','));
    if (skip) { skipped++; continue; }
    if (st !== 'deleted') break;   // stop at the first failure so it can be inspected
  }
  return { log: log, done: done, skipped: skipped, keptIds: keptIds };
}

// A library of a few tracks in memory, for the selftest: no Music.app needed. `cloud` maps a track
// id to its cloud status and `stuck` lists ids that Music.delete does not remove.
function fakeLibrary(ids, cloud, stuck) {
  var store = {};
  ids.forEach(function (id) { store[id] = true; });
  var refOf = function (id) {
    return { id: id, name: function () { return 'Song ' + id; },
             location: function () { throw new Error('cloud-only'); },
             cloudStatus: function () { return cloud[id] || 'matched'; }, enabled: function () { return true; } };
  };
  return {
    Music: { delete: function (ref) { if (stuck.indexOf(ref.id) < 0) delete store[ref.id]; } },
    lib: { tracks: { whose: function (q) { return store[q.id] ? [q.id] : []; }, byId: refOf } }
  };
}

function applySelftest(cfg) {
  var keeper = function (id, cloud) { return { id: id, kind: 'AAC audio file', cloud: cloud, local: false, ext: '' }; };
  var statuses = function (res) { return res.log.slice(1).map(function (l) { return l.split(',')[1].replace(/"/g, '').split(':')[0]; }); };
  // 10 and 30 have a usable keeper, 20's keeper became a subscription track: 20 is skipped and 30 still goes
  var f = fakeLibrary([1, 2, 10, 20, 30], { 2: 'subscription' }, []);
  var a = applyLosers(f.Music, f.lib, { losers: [10, 20, 30], keeperOf: { 10: keeper(1, 'matched'), 20: keeper(2, 'matched'), 30: keeper(1, 'matched') } }, cfg, 5, 0);
  // the limit counts deletes only: a skipped row does not use one up
  var g = fakeLibrary([1, 2, 10, 20, 30, 40], { 2: 'subscription' }, []);
  var b = applyLosers(g.Music, g.lib, { losers: [10, 20, 30, 40], keeperOf: { 10: keeper(1, 'matched'), 20: keeper(2, 'matched'), 30: keeper(1, 'matched'), 40: keeper(1, 'matched') } }, cfg, 2, 0);
  // a delete that does not take effect stops the run: 40 is never attempted
  var h = fakeLibrary([1, 10, 20, 40], {}, [20]);
  var c = applyLosers(h.Music, h.lib, { losers: [10, 20, 40], keeperOf: { 10: keeper(1, 'matched'), 20: keeper(1, 'matched'), 40: keeper(1, 'matched') } }, cfg, 5, 0);
  return { skipGoesOn: { done: a.done, skipped: a.skipped, statuses: statuses(a) },
           limitCountsDeletes: { done: b.done, skipped: b.skipped, statuses: statuses(b) },
           failureStops: { done: c.done, skipped: c.skipped, statuses: statuses(c) } };
}

function run(argv) {
  var mode = argv[0] || 'report';
  if (['report', 'apply', 'kinds', 'selftest'].indexOf(mode) < 0) return 'mode must be report, apply, kinds or selftest';
  var cfg = loadConfig(argv[1]);
  if (mode === 'selftest') return selftest(cfg);
  var out = argv[2];
  if (!out) return 'report path required';
  if (mode === 'kinds') return kindsReport(cfg, out);
  var limit = parseInt(argv[3] || '25', 10);
  var spot = parseInt(argv[4] || '5', 10);
  var onlyArtist = String(argv[5] || '').toLowerCase(), onlyAlbum = String(argv[6] || '').toLowerCase();

  var Music = Application('Music');
  var lib = Music.libraryPlaylists.at(0);
  var scanned = scan(lib, cfg, onlyArtist, onlyAlbum);
  var tracks = scanned.tracks, p = scanned.p;
  if (argv[7]) {   // kind, cloud status and count of every unmatched pair, for the wrapper to ask about
    $(p.unmatched.map(function (r) { return [r[3], r[4], r[5]].join('\t') + '\n'; }).join(''))
      .writeToFileAtomicallyEncodingError(argv[7], true, $.NSUTF8StringEncoding, null);
  }
  var text = p.rows.map(function (r) { return r.map(csvCell).join(','); }).join('\n') + '\n';
  $(text).writeToFileAtomicallyEncodingError(out, true, $.NSUTF8StringEncoding, null);

  var msg = tracks.length + ' tracks scanned; ' + p.groups.length + ' duplicate groups; ' +
            p.losers.length + ' marked DELETE';
  msg = unmatchedMessage(msg, p.unmatched);
  msg += warningMessage(p.warnings) + deadMessage(p.dead);
  if (spot > 0 && p.groups.length) {
    msg += '\nspot check, ' + Math.min(spot, p.groups.length) + ' random groups (verify these in Music):\n\n' +
           spotCheck(p.groups, spot).join('\n\n');
  }
  if (mode === 'apply') {
    var res = applyLosers(Music, lib, p, cfg, limit, 10);
    var logPath = out.replace(/\.csv$/, '') + '-deleted.csv';
    $(res.log.join('\n') + '\n').writeToFileAtomicallyEncodingError(logPath, true, $.NSUTF8StringEncoding, null);
    msg += '\ndeleted ' + res.done + ' of ' + p.losers.length + ' (limit ' + limit + ')' +
           (res.skipped ? '; skipped ' + res.skipped + ' whose keeper is no longer usable (status skipped in the log)' : '') +
           '; log ' + logPath + '; re-run to continue';
    if (argv[8] !== '0') msg += '\n' + verify(lib, cfg, onlyArtist, onlyAlbum, res.keptIds, p.losers.length - res.done);
  }
  return msg;
}
