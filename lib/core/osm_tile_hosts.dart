/// The base map address the app used until the tiles moved to its own
/// server. Kept only so a phone that still has it stored can be moved on
/// (see `AppSettings`); nothing is fetched from it.
const legacyOsmBaseTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

/// Whether [urlTemplate] points at the OpenStreetMap Foundation's own tile
/// servers. The app does not use them by itself, but an address typed into
/// the advanced settings can: their usage policy rules out saving areas, and
/// sets a pace.
bool isOsmTileHost(String urlTemplate) {
  var host = Uri.tryParse(urlTemplate.trim().replaceAll(RegExp(r'[{}]'), ''))?.host.toLowerCase() ?? '';
  while (host.endsWith('.')) {
    host = host.substring(0, host.length - 1);
  }
  return host == 'tile.openstreetmap.org' ||
      host.endsWith('.tile.openstreetmap.org') ||
      host == 'tile.osm.org' ||
      host.endsWith('.tile.osm.org');
}

/// Whether [urlTemplate] is the old default in any of the ways it has been
/// written: the plain host, the `{s}.` or `a.`/`b.`/`c.` mirrors, tile.osm.org,
/// with http or https.
bool isLegacyOsmBaseTileUrl(String urlTemplate) {
  if (!isOsmTileHost(urlTemplate)) return false;
  final path = urlTemplate.trim().replaceFirst(RegExp(r'^https?://[^/]+', caseSensitive: false), '');
  return path == '/{z}/{x}/{y}.png';
}
