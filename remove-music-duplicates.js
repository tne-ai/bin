// remove-music-duplicates.js — plan (and optionally apply) duplicate removal in Music.app.
//
// Driven by remove-music-duplicates.sh. The keep order is data: remove-music-duplicates.yaml, passed in
// as JSON (the wrapper converts it with yq). Run directly:
//   osascript -l JavaScript remove-music-duplicates.js report   rules.json out.csv [limit] [spot]
//   osascript -l JavaScript remove-music-duplicates.js apply    rules.json out.csv [limit] [spot]
//   osascript -l JavaScript remove-music-duplicates.js selftest rules.json   # no Music.app needed
//
// Duplicate = same name + artist + album (case/space-insensitive), durations within
// duration_tolerance_s. Exactly one track per group is kept, the rest are DELETE.
// Rules, ranking and tie-breaks all come from the config; nothing is hardcoded here.

ObjC.import('Foundation');

function norm(s) { return String(s || '').toLowerCase().replace(/\s+/g, ' ').trim(); }
function csvCell(v) { return '"' + String(v).replace(/"/g, '""') + '"'; }

function loadConfig(path) {
  var s = $.NSString.stringWithContentsOfFileEncodingError(path, $.NSUTF8StringEncoding, null);
  if (!s) throw new Error('cannot read rules: ' + path);
  var cfg = JSON.parse(ObjC.unwrap(s));
  if (!cfg.rules || !cfg.rules.length) throw new Error('no rules in ' + path);
  cfg.rules.forEach(function (r) {
    r._kind = r.kind ? new RegExp(r.kind, 'i') : null;
    r._cloud = r.cloud ? new RegExp(r.cloud, 'i') : null;
  });
  return cfg;
}

// first rule whose patterns all match; a config with no catch-all protects the rest
function classify(t, cfg) {
  for (var i = 0; i < cfg.rules.length; i++) {
    var r = cfg.rules[i];
    if (r._kind && !r._kind.test(String(t.kind || ''))) continue;
    if (r._cloud && !r._cloud.test(String(t.cloud || ''))) continue;
    return { protect: !!r.protect, rank: r.rank === undefined ? 9 : r.rank, cls: r.name };
  }
  return { protect: true, rank: 9, cls: 'no-rule' };
}

function compareBy(cfg) {
  return function (a, b) {
    var d = a._c.rank - b._c.rank;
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

// tracks: [{id,name,artist,album,duration,bitRate,plays,added,kind,cloud}]
// -> {rows: [header, ...], losers: [id, ...]}
function plan(tracks, cfg) {
  var groups = {};
  tracks.forEach(function (t) {
    t._c = classify(t, cfg);
    if (t._c.protect) return;
    var k = norm(t.name) + '|' + norm(t.artist) + '|' + norm(t.album);
    (groups[k] = groups[k] || []).push(t);
  });

  var rows = [['action', 'class', 'cloud', 'kind', 'name', 'artist', 'album',
               'duration', 'bitrate', 'plays', 'added', 'id', 'group']];
  var losers = [], found = [];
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
      c.sort(compareBy(cfg));
      found.push(c);
      c.forEach(function (t, n) {
        if (n > 0) losers.push(t.id);
        var added = t.added ? new Date(t.added).toISOString().slice(0, 10) : '';
        rows.push([n === 0 ? 'KEEP' : 'DELETE', t._c.cls, t.cloud, t.kind, t.name,
                   t.artist, t.album, Math.round(t.duration), t.bitRate, t.plays, added, t.id, found.length]);
      });
    });
  });
  return { rows: rows, losers: losers, groups: found };
}

// n random duplicate groups, KEEP first, so a human can check them in Music.app
function spotCheck(groups, n) {
  var pool = groups.slice(), pick = [];
  while (pick.length < n && pool.length) pick.push(pool.splice(Math.floor(Math.random() * pool.length), 1)[0]);
  return pick.map(function (c) {
    return c.map(function (t, i) {
      return (i === 0 ? 'KEEP   ' : 'DELETE ') + '[' + t._c.cls + '] ' + t.name + ' | ' + t.artist + ' | ' + t.album +
             ' | ' + t.kind + ' | ' + t.cloud + ' | ' + t.bitRate + ' kbps | ' + Math.round(t.duration) + ' s | id ' + t.id;
    }).join('\n');
  });
}

function selftest(cfg) {
  function T(id, kind, cloud, o) {
    return Object.assign({ id: id, name: 'Song', artist: 'A', album: 'B', duration: 200,
                           bitRate: 256, plays: 0, added: '2020-01-01', kind: kind, cloud: cloud }, o || {});
  }
  var r = plan([
    T(1, 'MPEG audio file', 'waiting', { bitRate: 320 }),
    T(2, 'MPEG audio file', 'uploaded', { bitRate: 128 }),
    T(3, 'Matched AAC audio file', 'matched'),
    T(4, 'MPEG audio file', 'uploaded', { duration: 300 }),            // different length: not a dup
    T(5, 'Purchased AAC audio file', 'purchased'),                     // protected
    T(6, 'MPEG audio file', 'uploaded', { name: 'Other' }),            // singleton
    T(7, 'MPEG audio file', 'uploaded', { bitRate: 128, plays: 5 }),   // same rank/bitrate as #2 -> plays decide
    T(8, 'AAC audio file', 'uploaded'),                                // uploaded AAC: never considered
  ], cfg);
  var spot = spotCheck(r.groups, 5);
  return JSON.stringify({ keep: r.rows.filter(function (x) { return x[0] === 'KEEP'; }).map(function (x) { return x[11]; }),
                          losers: r.losers.sort(), groups: r.groups.length, spot: spot.length,
                          spotKeepsFirst: spot.every(function (g) { return g.indexOf('KEEP') === 0; }) });
}

function run(argv) {
  var mode = argv[0] || 'report';
  if (mode !== 'report' && mode !== 'apply' && mode !== 'selftest') return 'mode must be report, apply or selftest';
  var cfg = loadConfig(argv[1]);
  if (mode === 'selftest') return selftest(cfg);
  var out = argv[2];
  if (!out) return 'report path required';
  var limit = parseInt(argv[3] || '25', 10);
  var spot = parseInt(argv[4] || '5', 10);

  var Music = Application('Music');
  var lib = Music.libraryPlaylists[0];
  var tr = lib.tracks;                     // includes cloud-only entries
  var f = {
    id: tr.id(), name: tr.name(), artist: tr.artist(), album: tr.album(),
    duration: tr.duration(), bitRate: tr.bitRate(), plays: tr.playedCount(),
    added: tr.dateAdded(), kind: tr.kind(), cloud: tr.cloudStatus()
  };
  var tracks = f.id.map(function (_, i) {
    return { id: f.id[i], name: f.name[i], artist: f.artist[i], album: f.album[i],
             duration: f.duration[i] || 0, bitRate: f.bitRate[i] || 0, plays: f.plays[i] || 0,
             added: f.added[i], kind: f.kind[i], cloud: f.cloud[i] };
  });

  var p = plan(tracks, cfg);
  var text = p.rows.map(function (r) { return r.map(csvCell).join(','); }).join('\n') + '\n';
  $(text).writeToFileAtomicallyEncodingError(out, true, $.NSUTF8StringEncoding, null);

  var msg = tracks.length + ' tracks scanned; ' + p.groups.length + ' duplicate groups; ' +
            p.losers.length + ' marked DELETE';
  if (spot > 0 && p.groups.length) {
    msg += '\nspot check, ' + Math.min(spot, p.groups.length) + ' random groups (verify these in Music):\n\n' +
           spotCheck(p.groups, spot).join('\n\n');
  }
  if (mode === 'apply') {
    var n = Math.min(limit, p.losers.length);
    for (var j = 0; j < n; j++) Music.delete(lib.tracks.byId(p.losers[j]));
    msg += '\ndeleted ' + n + ' of ' + p.losers.length + ' (limit ' + limit + '); re-run to continue';
  }
  return msg;
}
