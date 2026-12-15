import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skitracker/core/server_hosts.dart';
import 'package:skitracker/data/settings.dart';
import 'package:skitracker/services/offline_regions.dart';
import 'package:skitracker/services/strava.dart';

/// The app's server moved from ski-tracker.maxkendall.com to
/// falllineapp.co.uk. The old address keeps working for old installs; a
/// phone updated to this version moves over without the user doing anything,
/// and a server of the user's own is never touched.
void main() {
  const oldHost = 'https://ski-tracker.maxkendall.com';
  const newHost = 'https://falllineapp.co.uk';

  Future<AppSettings> load(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    final s = AppSettings();
    await s.load();
    return s;
  }

  test('the defaults are on the new address', () {
    expect(defaultServerUrl, newHost);
    expect(defaultBaseTileUrl, '$newHost/tiles/base/{z}/{x}/{y}.png');
    expect(legacyDefaultServerUrl, oldHost);
  });

  test('a stored old default server address is read as the new default', () async {
    for (final old in [oldHost, '$oldHost/', '$oldHost//', ' $oldHost ', 'https://SKI-TRACKER.maxkendall.com/']) {
      final s = await load({'serverUrl': old, 'displayName': 'Max'});
      expect(s.serverUrl, newHost, reason: old);
      expect(s.serverUrl == defaultServerUrl, isTrue, reason: 'shown as the default in Advanced');
      expect(s.displayName, 'Max');
      // Nothing stored is rewritten: an older version reading it again
      // still finds a server that works.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('serverUrl'), old);
      // Reloading (as the recording service does) reads it the same way.
      await s.reload();
      expect(s.serverUrl, newHost);
    }
  });

  test('a server of the user\'s own is left alone', () async {
    for (final own in [
      'https://ski.example.org',
      'http://10.0.0.5:3077',
      'https://ski-tracker.maxkendall.com.example.org',
      'https://example.org/ski-tracker.maxkendall.com',
      'https://ski-tracker.maxkendall.com/other',
      'http://ski-tracker.maxkendall.com',
    ]) {
      final s = await load({'serverUrl': own});
      expect(s.serverUrl, own, reason: own);
    }
    final typed = await load({});
    await typed.setServerUrl('https://ski.example.org');
    expect(typed.serverUrl, 'https://ski.example.org');
    // Typing the old address in picks the default.
    await typed.setServerUrl('$oldHost/');
    expect(typed.serverUrl, newHost);
  });

  test('a stored old default base map becomes the new one without marking tiles stale', () async {
    final s = await load({'baseTileUrl': legacyDefaultBaseTileUrl, 'baseTileUrlMigration': 1});
    expect(s.baseTileUrl, defaultBaseTileUrl);
    expect(s.baseTilesStaleBefore, isNull, reason: 'the same tiles from the same server');
    final own = await load({'baseTileUrl': 'https://tiles.example.org/{z}/{x}/{y}.png'});
    expect(own.baseTileUrl, 'https://tiles.example.org/{z}/{x}/{y}.png');
    // The old server's path with something else in it is the user's own.
    final odd = await load({'baseTileUrl': '$oldHost/tiles/other/{z}/{x}/{y}.png'});
    expect(odd.baseTileUrl, '$oldHost/tiles/other/{z}/{x}/{y}.png');
  });

  test('a group and an account made at the old address are asked at the new one', () async {
    final group = {
      'serverUrl': '$oldHost/',
      'code': '7KQ2-M4XD',
      'groupName': 'Crew',
      'groupToken': 't',
      'memberId': 'm',
      'memberSecret': 's',
    };
    final account = {'serverUrl': oldHost, 'accountId': 'a1', 'email': 'max@example.org', 'token': 'tok'};
    final s = await load({'group': jsonEncode(group), 'account': jsonEncode(account)});
    expect(s.group!.serverUrl, newHost);
    expect(s.group!.memberSecret, 's');
    expect(s.account!.serverUrl, newHost);
    expect(s.account!.token, 'tok');

    final own = await load({
      'group': jsonEncode({...group, 'serverUrl': 'https://ski.example.org'}),
      'account': jsonEncode({...account, 'serverUrl': 'https://ski.example.org'}),
    });
    expect(own.group!.serverUrl, 'https://ski.example.org');
    expect(own.account!.serverUrl, 'https://ski.example.org');
  });

  test('a saved area from the old address keeps its tiles and resumes from the new one', () {
    final saved = {
      'id': 'r1',
      'name': 'Val Thorens',
      'bounds': [45.28, 6.55, 45.32, 6.61],
      'minZoom': 10,
      'maxZoom': 15,
      'terrain': true,
      'createdAt': 1,
      'complete': true,
      'baseUrl': legacyDefaultBaseTileUrl,
    };
    final r = OfflineRegion.fromJson(saved)!;
    expect(r.baseUrl, defaultBaseTileUrl);
    expect(r.base, isTrue);
    expect(r.complete, isTrue, reason: 'nothing to download again');
    final own = OfflineRegion.fromJson({...saved, 'baseUrl': 'https://tiles.example.org/{z}/{x}/{y}.png'})!;
    expect(own.baseUrl, 'https://tiles.example.org/{z}/{x}/{y}.png');
  });

  test('Strava sends the skier back to the address registered with Strava', () {
    expect(stravaCallbackServer(newHost), oldHost);
    expect(stravaCallbackServer('$oldHost/'), oldHost);
    expect(stravaCallbackServer('https://ski.example.org'), 'https://ski.example.org');
    final url = StravaApi().authorizeUrl(newHost, const StravaPending('1', 'st', 'k'));
    expect(url.queryParameters['redirect_uri'], '$oldHost/strava/callback');
  });

  test('canonicalServerUrl only maps the app\'s own server', () {
    expect(canonicalServerUrl('https://www.falllineapp.co.uk/'), newHost);
    expect(canonicalServerUrl(newHost), newHost);
    expect(canonicalServerUrl('https://falllineapp.co.uk:8443'), 'https://falllineapp.co.uk:8443');
    expect(canonicalServerUrl(''), '');
  });
}
