/// The app's own server: friend groups, accounts, invite pages, map tiles,
/// piste tiles and the Strava hand-over. Pure Dart.
const defaultServerUrl = 'https://falllineapp.co.uk';

/// The base map: PNG tiles drawn on the app's own server from OpenStreetMap
/// data (a Protomaps extract). See `server/tiles/README.md`.
const defaultBaseTileUrl = '$defaultServerUrl/tiles/base/{z}/{x}/{y}.png';

/// Where the server was until it moved to [defaultServerUrl]. It is the same
/// server and keeps answering there for installs of older versions, so
/// stored credentials, links and tiles from it stay good. The app itself
/// asks [defaultServerUrl], except that Strava still sends the skier back
/// here (see `stravaCallbackServer`).
const legacyDefaultServerUrl = 'https://ski-tracker.maxkendall.com';

/// The base map tile address under [legacyDefaultServerUrl] (what older
/// versions stored as the default base map).
const legacyDefaultBaseTileUrl = '$legacyDefaultServerUrl/tiles/base/{z}/{x}/{y}.png';

/// Host names that are the app's own server ([defaultServerUrl], its www
/// form and [legacyDefaultServerUrl]).
const ownServerHosts = {'falllineapp.co.uk', 'www.falllineapp.co.uk', 'ski-tracker.maxkendall.com'};

final _ownServer = RegExp(r'^https://([a-z0-9.\-]+)/*$', caseSensitive: false);

/// [url] with any address of the app's own server ([ownServerHosts], https,
/// no path, with or without a trailing slash, any case) written as
/// [defaultServerUrl]. Anything else, such as a self-hosted server, is
/// returned unchanged.
String canonicalServerUrl(String url) {
  final m = _ownServer.firstMatch(url.trim());
  if (m != null && ownServerHosts.contains(m.group(1)!.toLowerCase())) return defaultServerUrl;
  return url;
}

/// [template] with the old default base map address
/// ([legacyDefaultBaseTileUrl]) replaced by the one on [defaultServerUrl].
/// The tiles are the same, so nothing already stored becomes stale.
String canonicalBaseTileUrl(String template) {
  final t = template.trim();
  if (t.toLowerCase() == legacyDefaultBaseTileUrl.toLowerCase()) return defaultBaseTileUrl;
  return template;
}
