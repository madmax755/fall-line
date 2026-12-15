import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skitracker/data/settings.dart';
import 'package:skitracker/services/offline_regions.dart';
import 'package:skitracker/services/tile_cache.dart';
import 'package:skitracker/ui/offline_maps_screen.dart';
import 'package:skitracker/ui/ski_map.dart';

/// Where map tiles come from: the app's own server, and nobody else's unless
/// the user says so in the advanced settings.
void main() {
  const ours = 'https://ski-tracker.maxkendall.com/tiles/base/{z}/{x}/{y}.png';

  Future<AppSettings> load(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    final s = AppSettings();
    await s.load();
    return s;
  }

  test('the defaults point at our server', () async {
    expect(defaultBaseTileUrl, ours);
    expect(terrainTileUrl, 'https://ski-tracker.maxkendall.com/tiles/terrain/{z}/{x}/{y}.png');
    expect(legacyOsmBaseTileUrl, 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');
    final fresh = await load({});
    expect(fresh.baseTileUrl, ours);
    expect(fresh.baseTilesStaleBefore, isNull, reason: 'a new phone has no tiles from elsewhere');
    // Nothing is written for a phone that never stored an address.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('baseTileUrl'), isNull);
    expect(TileStore.urlFor(defaultBaseTileUrl, 14, 8504, 5833), 'https://ski-tracker.maxkendall.com/tiles/base/14/8504/5833.png');
  });

  test('a stored old default, however it was written, becomes the new default and is stored as such', () async {
    for (final old in [
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      'http://tile.openstreetmap.org/{z}/{x}/{y}.png',
      'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
      'https://a.tile.openstreetmap.org/{z}/{x}/{y}.png',
      'https://tile.osm.org/{z}/{x}/{y}.png',
      'https://{s}.tile.osm.org/{z}/{x}/{y}.png',
      ' https://TILE.OpenStreetMap.org/{z}/{x}/{y}.png ',
    ]) {
      expect(isLegacyOsmBaseTileUrl(old), isTrue, reason: old);
      final before = DateTime.now().subtract(const Duration(seconds: 1));
      final s = await load({'baseTileUrl': old, 'displayName': 'Max'});
      expect(s.baseTileUrl, ours, reason: old);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('baseTileUrl'), ours, reason: old);
      // The tiles on the phone are OpenStreetMap's: marked for replacement.
      expect(s.baseTilesStaleBefore, isNotNull);
      expect(s.baseTilesStaleBefore!.isAfter(before), isTrue);
      // Other settings are untouched.
      expect(s.displayName, 'Max');
      // And it stays so on the next start, with the same mark.
      final mark = s.baseTilesStaleBefore;
      final again = AppSettings();
      await again.load();
      expect(again.baseTileUrl, ours);
      expect(again.baseTilesStaleBefore, mark);
    }
  });

  test('an address of the user\'s own is left alone', () async {
    for (final own in [
      'https://tiles.example.org/{z}/{x}/{y}.png',
      'https://tiles.example.org/osm/{z}/{x}/{y}{r}.png',
      'https://tile.openstreetmap.org.example.com/{z}/{x}/{y}.png',
      // Not the standard layer: somebody typed this.
      'https://tile.openstreetmap.org/cycle/{z}/{x}/{y}.png',
    ]) {
      expect(isLegacyOsmBaseTileUrl(own), isFalse, reason: own);
      final s = await load({'baseTileUrl': own});
      expect(s.baseTileUrl, own);
      expect(s.baseTilesStaleBefore, isNull);
      // Loading wrote nothing at all.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('baseTileUrl'), own);
      expect(prefs.getKeys(), {'baseTileUrl'});
    }
  });

  test('the move happens once: OpenStreetMap typed into Advanced afterwards stays, without saving areas', () async {
    final s = await load({'baseTileUrl': legacyOsmBaseTileUrl});
    expect(s.baseTileUrl, ours);
    await s.setBaseTileUrl(legacyOsmBaseTileUrl);
    final again = AppSettings();
    await again.load();
    expect(again.baseTileUrl, legacyOsmBaseTileUrl);
    expect(allowsBulkBaseTiles(again.baseTileUrl), isFalse);
    // Reset in Advanced: back to our server.
    await again.setBaseTileUrl('');
    expect(again.baseTileUrl, ours);
    expect(allowsBulkBaseTiles(again.baseTileUrl), isTrue);
  });

  test('changing the address marks the tiles on the phone as the other server\'s; setting it again does not', () async {
    final s = await load({});
    await s.setBaseTileUrl(ours);
    expect(s.baseTilesStaleBefore, isNull);
    await s.setBaseTileUrl('https://tiles.example.org/{z}/{x}/{y}.png');
    final mark = s.baseTilesStaleBefore;
    expect(mark, isNotNull);
    await s.setBaseTileUrl('https://tiles.example.org/{z}/{x}/{y}.png');
    expect(s.baseTilesStaleBefore, mark);
    final again = AppSettings();
    await again.load();
    expect(again.baseTilesStaleBefore!.millisecondsSinceEpoch, mark!.millisecondsSinceEpoch);
  });

  test('saving an area: allowed from our server and from any other, refused from OpenStreetMap\'s', () {
    expect(allowsBulkBaseTiles(defaultBaseTileUrl), isTrue);
    expect(allowsBulkBaseTiles('https://tiles.example.org/{z}/{x}/{y}.png'), isTrue);
    expect(allowsBulkBaseTiles(legacyOsmBaseTileUrl), isFalse);
    expect(allowsBulkBaseTiles('https://c.tile.openstreetmap.org/{z}/{x}/{y}.png'), isFalse);
    expect(allowsBulkBaseTiles('https://tile.osm.org/{z}/{x}/{y}.png'), isFalse);
  });

  test('the credit on the map and under the saved areas says who made and who serves the tiles', () {
    expect(mapAttributionText(baseTileUrl: defaultBaseTileUrl, relief: true),
        '© OpenStreetMap contributors · Protomaps · relief: Mapzen terrain');
    expect(mapAttributionText(baseTileUrl: defaultBaseTileUrl, relief: false), '© OpenStreetMap contributors · Protomaps');
    // Another base map is not Protomaps'; pistes and lifts are OpenStreetMap's all the same.
    expect(mapAttributionText(baseTileUrl: 'https://tiles.example.org/{z}/{x}/{y}.png', relief: false),
        '© OpenStreetMap contributors');
    expect(baseMapCredit(defaultBaseTileUrl),
        'Base map © OpenStreetMap contributors (ODbL) via Protomaps, served by ski-tracker.maxkendall.com.');
    expect(baseMapCredit('https://tiles.example.org/{z}/{x}/{y}.png'),
        'Base map from tiles.example.org, set in Advanced; its own terms apply.');
  });

  test('no tile server but ours is written anywhere in the app', () {
    // The one file that may name OpenStreetMap's tile hosts: it recognises
    // them (to move a phone off the old default, and to refuse saving areas
    // from them) and fetches nothing.
    const recognisesThem = 'lib/core/osm_tile_hosts.dart';
    final osmTiles = RegExp(r'tile\.openstreetmap\.org|tile\.osm\.org', caseSensitive: false);
    final gone = RegExp(r'opensnowmap|amazonaws\.com|elevation-tiles-prod', caseSensitive: false);
    int files = 0;
    bool sawRecogniser = false;
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      files++;
      final path = f.path.replaceAll(r'\', '/');
      final code = f.readAsStringSync();
      expect(gone.hasMatch(code), isFalse, reason: '$path names a server the app no longer uses');
      if (path == recognisesThem) {
        sawRecogniser = true;
        expect(code, contains('legacyOsmBaseTileUrl'));
        // Recognised, never fetched: no client in this file.
        expect(code, isNot(contains('http.')));
        continue;
      }
      expect(osmTiles.hasMatch(code), isFalse, reason: '$path names an OpenStreetMap tile server');
    }
    expect(files, greaterThan(50));
    expect(sawRecogniser, isTrue);
  });
}
