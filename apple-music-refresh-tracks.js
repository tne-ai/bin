// apple-music-refresh-tracks.js — ask Music.app to re-read the tags of tracks from their files.
//
// Driven by billboard-mp3-grouping.py -m. Run directly:
//   osascript -l JavaScript apple-music-refresh-tracks.js '^billboard.*100'
//
// Music does not notice a tag edited outside it. `refresh` on a file track re-reads that file. It
// changes only the tag fields Music holds for the track, never the file and never the library
// entry, so it is safe to repeat. Matches every track whose Album or Grouping matches the regex
// (case-insensitive), the albums a chart snapshot tag fix touches.
function run(argv) {
	var re = new RegExp(argv[0] || '^billboard.*100', 'i');
	var music = Application('Music');
	var tracks = music.libraryPlaylists.at(0).tracks;
	var album = tracks.album(), grouping = tracks.grouping(), id = tracks.id();
	var done = 0, skipped = 0;
	for (var i = 0; i < id.length; i++) {
		if (!re.test(album[i]) && !re.test(grouping[i])) continue;
		try {
			music.refresh(tracks.byId(id[i]));
			done++;
		} catch (e) {
			skipped++; // a cloud-only track has no file to re-read
		}
	}
	return 'Music re-read ' + done + ' tracks (' + skipped + ' have no file to read)';
}
