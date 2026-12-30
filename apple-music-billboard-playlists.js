// apple-music-billboard-playlists.js — turn Billboard chart-snapshot albums into playlists in Music.app.
//
// Driven by apple-music-billboard-playlists.sh. Run directly:
//   osascript -l JavaScript apple-music-billboard-playlists.js report   rules.json out.csv [limit] [albumRegex] [scriptDir]
//   osascript -l JavaScript apple-music-billboard-playlists.js apply    rules.json out.csv [limit] [albumRegex] [scriptDir]
//   osascript -l JavaScript apple-music-billboard-playlists.js selftest rules.json "" "" "" scriptDir   # no Music.app needed
//
// A snapshot album ("Billboard 100 2012-01-28") is one week of a chart, so the same song sits on
// many of them. Each snapshot becomes a playlist of the same name. A playlist entry points at ONE
// atomic track per song: the original (same name and artist, on a non-snapshot album, not protected,
// playable), else the best snapshot copy, which then stays as that song's atomic track.
// The rules table and helpers (classify, eligible, scan) are the ones remove-music-duplicates.js
// uses, loaded from that file so there is one definition of "protected" and "playable".
// This script never deletes a track. Removing the snapshot copies that become redundant is a
// separate, later step (see the CSV action column: SHARED rows).

ObjC.import('Foundation');

// Load the helpers from remove-music-duplicates.js, renaming its run() so it does not replace ours.
function loadMusicHelpers(dir) {
  var s = $.NSString.stringWithContentsOfFileEncodingError(dir + '/remove-music-duplicates.js', $.NSUTF8StringEncoding, null);
  if (!s) throw new Error('cannot read ' + dir + '/remove-music-duplicates.js');
  (0, eval)(ObjC.unwrap(s).replace(/\nfunction run\(argv\)/, '\nfunction musicDuplicatesRun(argv)'));
}

// better first: lowest rank, then highest bit rate, then oldest id
function bbBetter(a, b) {
  return (a._c.rank - b._c.rank) || ((b.bitRate || 0) - (a.bitRate || 0)) || (a.id - b.id);
}

function bbKey(t) { return norm(t.name) + '|' + norm(t.artist); }

// Is this track part of a chart snapshot, and under which name? Its album can say so ("Billboard 100
// 2015-04-03"). With grouping_tag (the default) so can its Grouping tag, which lets a track keep its
// real album: Grouping "Billboard Hot 100 2023" on a track whose album is "SOS". null when neither does.
function bbChart(t, groups, pc, albumRe) {
  var a = String(t.album || '');
  if (albumRe.test(a)) return { name: a, viaTag: false };
  var g = String((groups || {})[t.id] || '');
  return pc.grouping_tag !== false && g && albumRe.test(g) ? { name: g, viaTag: true } : null;
}

// Which playlist a snapshot album belongs to. group_by album: its own. group_by year: the year in its
// name picks one composite ("Billboard 100 2015-04-03" and "Billboard 100 2015" both go to
// "Billboard 100 2015"). Tags cut an album name at 30 characters and drop the date ("Billboard Hot 100
// Singles Char"), so with year_from_tag the track's year tag is the fallback. With neither, the album
// keeps its own playlist. All of it is config.
function bbGroupName(album, pc, tagYear) {
  if ((pc.group_by || 'album') !== 'year') return album;
  var m = new RegExp(pc.year_re || '(?:19|20)\\d\\d').exec(album);
  var y = m ? m[0] : (pc.year_from_tag !== false && tagYear > 0 ? String(tagYear) : '');
  return y ? (pc.year_name || 'Billboard {size} {year}').replace('{year}', y).replace('{size}', bbSize(album, pc)) : album;
}

// The regex of a chart snapshot: "billboard", optional "hot", then the number of playlists.chart_number
// (a regex: up to 3 digits ending in 0 or 5 unless set). The number is group 1.
function bbAlbumRe(pc) {
  return new RegExp('^billboard\\s+(?:hot\\s+)?(' + (pc.chart_number || '\\d{0,2}[05]') + ')\\b', 'i');
}

// The chart size an album name holds: the number after "Billboard", or '' when it is not a chart.
function bbSize(album, pc) {
  var m = bbAlbumRe(pc).exec(album);
  return m ? m[1] : '';
}

// Plan the playlists. tracks carry _c (classify), local and ext (from scan); pos maps id to
// [disc, track] so entries keep album order; years maps id to the year tag, groups to the Grouping tag.
// A track found through its Grouping has a real album, so it is its own original.
function bbPlan(tracks, cfg, albumRe, pos, years, groups) {
  years = years || {};
  var originals = {}, snaps = {}, albums = {}, pc = cfg.playlists || {};
  tracks.forEach(function (t) {
    t._c = t._c || classify(t, cfg);
    var chart = bbChart(t, groups, pc, albumRe), real = !t._c.protect && eligible(t, cfg);
    if (chart) {
      t._chart = chart.name;
      (snaps[bbKey(t)] = snaps[bbKey(t)] || []).push(t);
      var g = bbGroupName(chart.name, pc, years[t.id]);
      (albums[g] = albums[g] || []).push(t);
      if (chart.viaTag && real) (originals[bbKey(t)] = originals[bbKey(t)] || []).push(t);
    } else if (real) {
      (originals[bbKey(t)] = originals[bbKey(t)] || []).push(t);
    }
  });
  var atomic = {};   // song key -> the track every playlist entry for that song points at
  Object.keys(snaps).forEach(function (k) {
    var o = (originals[k] || []).slice().sort(bbBetter)[0];
    var usable = snaps[k].filter(function (t) { return eligible(t, cfg); });
    var best = (usable.length ? usable : snaps[k]).slice().sort(bbBetter)[0];
    atomic[k] = o ? { track: o, source: 'ORIGINAL' } : { track: best, source: 'ATOMIC' };
  });
  var rows = [['playlist', 'position', 'name', 'artist', 'snapshot_id', 'action', 'atomic_id', 'atomic_album']];
  var lists = Object.keys(albums).sort().map(function (name) {
    var ts = albums[name].slice().sort(function (a, b) {
      var pa = pos[a.id] || [0, 0], pb = pos[b.id] || [0, 0];
      return (a._chart < b._chart ? -1 : a._chart > b._chart ? 1 : 0) ||
             (pa[0] - pb[0]) || (pa[1] - pb[1]) || (a.id - b.id);
    });
    var seen = {}, entries = [];   // a song is in a playlist once, even when several snapshots in it have it
    ts.forEach(function (t, i) {
      var a = atomic[bbKey(t)], action = a.source;
      if (action === 'ATOMIC' && a.track.id !== t.id) action = 'SHARED';   // another snapshot holds the atomic copy
      rows.push([name, i + 1, t.name, t.artist, t.id, action, a.track.id, a.track.album]);
      if (seen[a.track.id]) return;
      seen[a.track.id] = true;
      entries.push({ snapshot: t, atomic: a.track, action: action });
    });
    return { name: name, entries: entries };
  });
  var count = function (x) { return rows.filter(function (r) { return r[5] === x; }).length; };
  return { rows: rows, lists: lists, original: count('ORIGINAL'), atomic: count('ATOMIC'), shared: count('SHARED') };
}

function bbSelftest(cfg) {
  function T(id, name, album, kind, cloud, o) {
    return Object.assign({ id: id, name: name, artist: 'A', album: album, kind: kind, cloud: cloud,
                           enabled: true, local: true, ext: 'mp3', bitRate: 256, duration: 200 }, o || {});
  }
  var tracks = [
    T(1, 'Radioactive', 'Billboard 100 2012-01-28', 'MPEG audio file', 'unknown'),
    T(2, 'Radioactive', 'Billboard 100 2012-02-25', 'MPEG audio file', 'unknown', { bitRate: 320 }),
    T(3, 'Radioactive', 'Night Visions', 'MPEG audio file', 'unknown'),
    T(4, 'Ho Hey', 'Billboard 100 2012-01-28', 'MPEG audio file', 'unknown'),
    T(5, 'Ho Hey', 'Billboard 100 2012-02-25', 'MPEG audio file', 'unknown', { bitRate: 320 }),
    T(6, 'Some Nights', 'Billboard 100 2012-01-28', 'Apple Music AAC audio file', 'subscription', { local: false })
  ];
  var byAlbum = Object.assign({}, cfg, { playlists: { group_by: 'album' } });
  var p = bbPlan(tracks, byAlbum, /^billboard/i, {});
  var act = function (id) { return p.rows.filter(function (r) { return r[4] === id; }).map(function (r) { return r[5] + ':' + r[6]; }).join(','); };
  var bad = [];
  if (act(1) !== 'ORIGINAL:3' || act(2) !== 'ORIGINAL:3') bad.push('original is the atomic track: ' + act(1) + ' ' + act(2));
  if (act(5) !== 'ATOMIC:5') bad.push('best snapshot copy is atomic: ' + act(5));
  if (act(4) !== 'SHARED:5') bad.push('other snapshot shares it: ' + act(4));
  if (act(6) !== 'ATOMIC:6') bad.push('protected lone song stays: ' + act(6));
  if (p.lists.length !== 2) bad.push('two playlists, got ' + p.lists.length);
  if (p.rows.some(function (r) { return r[4] === 3; })) bad.push('an original is never a snapshot row');
  var y = bbPlan(tracks, Object.assign({}, cfg, { playlists: { group_by: 'year', year_name: 'Billboard 100 {year}' } }), /^billboard/i, {});
  var yl = y.lists.map(function (l) { return l.name + ':' + l.entries.length; }).join(',');
  if (yl !== 'Billboard 100 2012:3') bad.push('one composite per year, a song once in it: ' + yl);
  if (y.rows.length !== 6) bad.push('every snapshot track still has a row: ' + (y.rows.length - 1));
  var sz = bbPlan([T(20, 'A', 'Billboard 40 2012-02-04', 'MPEG audio file', 'unknown'), T(21, 'B', 'Billboard 100 2012-02-04', 'MPEG audio file', 'unknown')],
    Object.assign({}, cfg, { playlists: { group_by: 'year', year_name: 'Billboard {size} {year}', chart_number: '40|100' } }), bbAlbumRe({ chart_number: '40|100' }), {});
  var szl = sz.lists.map(function (l) { return l.name; }).sort().join('|');
  if (szl !== 'Billboard 100 2012|Billboard 40 2012') bad.push('each chart size has its own year composite: ' + szl);
  if (!bbAlbumRe({}).test('Billboard 200 2012') || !bbAlbumRe({}).test('Billboard 125 2008') || bbAlbumRe({}).test('Billboard 123 2012') || bbAlbumRe({}).test('Billboard 1985')) bad.push('by default a chart number is up to 3 digits ending in 0 or 5');
  if (bbAlbumRe({ chart_number: '40|100' }).test('Billboard 200 2012')) bad.push('chart_number narrows the charts');
  if (bbAlbumRe({}).test('Billboard Top 40 2012') || !bbAlbumRe({}).test('Billboard Hot 100 2012')) bad.push('the number follows Billboard, Hot allowed');
  var odd = bbPlan([T(7, 'X', 'Billboard Top Hits', 'MPEG audio file', 'unknown')], Object.assign({}, cfg, { playlists: { group_by: 'year' } }), /^billboard/i, {});
  if (odd.lists[0].name !== 'Billboard Top Hits') bad.push('an album with no year keeps its own playlist: ' + odd.lists[0].name);
  var tagged = bbPlan([T(8, 'Y', 'Billboard Hot 100 Singles Char', 'MPEG audio file', 'unknown'), T(9, 'Z', 'Billboard Hot 100', 'MPEG audio file', 'unknown')],
    Object.assign({}, cfg, { playlists: { group_by: 'year' } }), /^billboard.*100/i, {}, { 8: 2016, 9: 0 });
  var tl = tagged.lists.map(function (l) { return l.name; }).sort().join('|');
  if (tl !== 'Billboard 100 2016|Billboard Hot 100') bad.push('a year-less album takes the year tag, none keeps its name: ' + tl);
  var gcfg = Object.assign({}, cfg, { playlists: { group_by: 'year', year_name: 'Billboard 100 {year}' } });
  var gt = [T(10, 'Espresso', 'Short n Sweet', 'MPEG audio file', 'unknown'), T(11, 'Cupid', 'Cupid Single', 'MPEG audio file', 'unknown'),
            T(12, 'Cupid', 'Billboard 100 2023-03-04', 'MPEG audio file', 'unknown')];
  var gp = bbPlan(gt, gcfg, /^billboard.*100/i, {}, {}, { 10: 'Billboard Hot 100 2024', 11: 'someone@example.com', 12: '' });
  var gl = gp.lists.map(function (l) { return l.name + ':' + l.entries.map(function (e) { return e.atomic.id + e.action[0]; }).join('+'); }).join(',');
  if (gl !== 'Billboard 100 2023:11O,Billboard 100 2024:10O') bad.push('Grouping picks the chart, the real album stays the original: ' + gl);
  var off = bbPlan(gt, Object.assign({}, gcfg, { playlists: { group_by: 'year', grouping_tag: false } }), /^billboard.*100/i, {}, {}, { 10: 'Billboard Hot 100 2024' });
  if (off.lists.map(function (l) { return l.name; }).join() !== 'Billboard 100 2023') bad.push('grouping_tag false ignores Grouping');
  bbCollisionSelftest(p, bad);
  return bad.length ? 'SELFTEST FAILED\n' + bad.join('\n') : 'selftest ok';
}

// A fake Music holding some playlists, enough to run bbApply: whose/make/delete/duplicate.
function bbFakeMusic(existing) {
  var lists = existing.map(function (e) { return { name: e[0], smart: e[1], tracks: new Array(e[2]) }; });
  var M = {
    lists: lists, deleted: [],
    userPlaylists: { whose: function (q) {
      return lists.filter(function (l) { return l.name === q.name; }).map(function (l) {
        return { smart: function () { return l.smart; }, tracks: l.tracks, ref: l };
      });
    } },
    make: function (o) { var l = { name: o.withProperties.name, smart: false, tracks: [] }; lists.push(l); return l; },
    duplicate: function (t, o) { o.to.tracks.push(t); },
    delete: function (h) { M.deleted.push(h.ref.name); lists.splice(lists.indexOf(h.ref), 1); }
  };
  return M;
}

// Name collisions: skip leaves it and warns, prefix makes "<prefix><name>", replace deletes and remakes.
function bbCollisionSelftest(plan, bad) {
  var lib = { tracks: { byId: function (id) { return id; } } };
  [['skip', 'WARN skipped "Billboard 100 2012-01-28": smart playlist with 5 tracks', 2, 0],
   ['prefix', 'made "Atomic Billboard 100 2012-01-28" instead', 3, 0],
   ['replace', 'replaced "Billboard 100 2012-01-28", was a smart playlist with 5 tracks', 2, 1]].forEach(function (c) {
    var M = bbFakeMusic([['Billboard 100 2012-01-28', true, 5]]);
    var msg = bbApply(M, lib, plan, 5, c[0], 'Atomic ');
    if (msg.indexOf(c[1]) < 0) bad.push(c[0] + ' warns: ' + msg);
    if (M.lists.length !== c[2]) bad.push(c[0] + ' leaves ' + M.lists.length + ' playlists, wanted ' + c[2]);
    if (M.deleted.length !== c[3]) bad.push(c[0] + ' deletes ' + M.deleted.length + ' playlists, wanted ' + c[3]);
    if (msg.indexOf('VERIFY OK') < 0) bad.push(c[0] + ' verify: ' + msg);
  });
  var M2 = bbFakeMusic([['Billboard 100 2012-01-28', true, 5], ['Atomic Billboard 100 2012-01-28', false, 1]]);
  if (bbApply(M2, lib, plan, 5, 'prefix', 'Atomic ').indexOf('"Atomic Billboard 100 2012-01-28" exists too') < 0) bad.push('a taken prefixed name is skipped');
}

// Create the playlists (at most limit new ones) and put the atomic tracks in. Never deletes a track.
// A name that is already taken is handled by mode: skip (default, warn), prefix (new name, warn) or
// replace (delete that playlist, then make it again). The prefix and the default come from the yaml.
function bbKind(Music, name) {
  var p = Music.userPlaylists.whose({ name: name })[0];
  return (p.smart() ? 'smart' : 'plain') + ' playlist with ' + p.tracks.length + ' tracks';
}

function bbApply(Music, lib, plan, limit, mode, prefix) {
  var made = 0, skipped = 0, prefixed = 0, replaced = 0, bad = [], warn = [];
  for (var i = 0; i < plan.lists.length; i++) {
    var L = plan.lists[i], name = L.name;
    var taken = Music.userPlaylists.whose({ name: name }).length > 0;
    if (taken && mode === 'skip') { skipped++; warn.push('skipped "' + name + '": ' + bbKind(Music, name)); continue; }
    if (taken && mode === 'prefix') {
      var other = prefix + name;
      if (Music.userPlaylists.whose({ name: other }).length > 0) { skipped++; warn.push('skipped "' + name + '": "' + other + '" exists too'); continue; }
      warn.push('"' + name + '" is a ' + bbKind(Music, name) + ', made "' + other + '" instead');
      name = other; prefixed++;
    }
    if (made >= limit) break;
    if (taken && mode === 'replace') {
      warn.push('replaced "' + name + '", was a ' + bbKind(Music, name));
      Music.delete(Music.userPlaylists.whose({ name: name })[0]); replaced++;
    }
    // make, not userPlaylists.push(UserPlaylist(...)): Music rejects the push with "Can't convert types" (-1700)
    var pl = Music.make({ new: 'playlist', withProperties: { name: name } });
    L.entries.forEach(function (e) { Music.duplicate(lib.tracks.byId(e.atomic.id), { to: pl }); });
    var got = pl.tracks.length;
    if (got !== L.entries.length) bad.push(name + ': ' + got + ' of ' + L.entries.length);
    made++;
  }
  return 'playlists made ' + made + ' (' + prefixed + ' with the prefix, ' + replaced + ' replaced), name taken and skipped ' + skipped +
         ', left for the next run ' + Math.max(0, plan.lists.length - made - skipped) +
         (warn.length ? '\nWARN ' + warn.join('\nWARN ') : '') +
         (bad.length ? '\nVERIFY FAILED ' + bad.join('; ') : '\nVERIFY OK');
}

function run(argv) {
  var mode = argv[0] || 'report';
  if (['report', 'apply', 'selftest'].indexOf(mode) < 0) return 'mode must be report, apply or selftest';
  loadMusicHelpers(argv[5] || '.');
  var cfg = loadConfig(argv[1]);
  if (mode === 'selftest') return bbSelftest(cfg);
  // argv: mode rules csv limit pattern dir collide. Checked before Music is touched.
  var pc = cfg.playlists || {}, collide = argv[6] || pc.on_collision || 'skip';
  if (['skip', 'prefix', 'replace'].indexOf(collide) < 0) return 'collision mode must be skip, prefix or replace, got ' + collide;
  var out = argv[2];
  if (!out) return 'report path required';
  var limit = parseInt(argv[3] || '5', 10);
  var albumRe = argv[4] ? new RegExp(argv[4], 'i') : bbAlbumRe(cfg.playlists || {});

  var Music = Application('Music');
  var lib = Music.libraryPlaylists.at(0);
  var scanned = scan(lib, cfg, '', '');
  var tr = lib.tracks, ids = tr.id(), discs = tr.discNumber(), nums = tr.trackNumber(), tags = tr.year(), grp = tr.grouping(),
      pos = {}, years = {}, groups = {};
  ids.forEach(function (id, i) { pos[id] = [discs[i] || 0, nums[i] || 0]; years[id] = tags[i] || 0; groups[id] = grp[i] || ''; });
  var p = bbPlan(scanned.tracks, cfg, albumRe, pos, years, groups);
  $(p.rows.map(function (r) { return r.map(csvCell).join(','); }).join('\n') + '\n')
    .writeToFileAtomicallyEncodingError(out, true, $.NSUTF8StringEncoding, null);
  var msg = scanned.tracks.length + ' tracks scanned; ' + p.lists.length + ' snapshot playlists; ' +
            (p.rows.length - 1) + ' entries: ' + p.original + ' point at an original, ' + p.atomic +
            ' are the atomic copy, ' + p.shared + ' share one in another snapshot (redundant once playlists exist)';
  if (mode === 'apply') msg += '\n' + bbApply(Music, lib, p, limit, collide, pc.prefix || 'Atomic ');
  return msg;
}
