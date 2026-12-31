import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:skitracker/core/tip_tiers.dart';
import 'package:skitracker/services/tip_jar.dart';
import 'package:skitracker/services/tip_store.dart';
import 'package:skitracker/ui/settings/tip_jar_sheet.dart';
import 'package:skitracker/ui/settings_screen.dart';

import 'support/fake_phone.dart';
import 'support/fake_tip_store.dart';
import 'support/settings_app.dart';

void main() {
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'Fall Line',
      packageName: 'app',
      version: '1.2.3',
      buildNumber: '45',
      buildSignature: '',
      installerStore: null,
    ),
  );

  group('tip jar', () {
    test('loads the three products and keeps the store prices', () async {
      final store = FakeTipStore();
      addTearDown(store.close);
      final tips = TipJar(store: store);
      addTearDown(tips.dispose);
      await tips.load();
      expect(tips.phase, TipJarPhase.ready);
      expect(tips.offers.map((o) => o.id), [
        tipSmallId,
        tipMediumId,
        tipLargeId,
      ]);
      expect(tips.priceOf(tipSmallId), '£2.29');
      expect(tips.priceOf(tipMediumId), '£4.99');
      expect(tips.priceOf(tipLargeId), '£9.99');
    });

    test('store missing: unavailable, no products', () async {
      final store = FakeTipStore(available: false);
      addTearDown(store.close);
      final tips = TipJar(store: store);
      addTearDown(tips.dispose);
      await tips.load();
      expect(tips.phase, TipJarPhase.unavailable);
      expect(tips.offers, isEmpty);
      expect(store.queries, 0);
    });

    test('no products returned: unavailable', () async {
      final store = FakeTipStore(
        catalog: const TipCatalog(
          notFound: [tipSmallId, tipMediumId, tipLargeId],
        ),
      );
      addTearDown(store.close);
      final tips = TipJar(store: store);
      addTearDown(tips.dispose);
      await tips.load();
      expect(tips.phase, TipJarPhase.unavailable);
      expect(tips.unavailableReason, contains('did not return'));
    });

    test('store that never answers: unavailable after the timeout', () async {
      final store = FakeTipStore(hang: true);
      addTearDown(store.close);
      final tips = TipJar(
        store: store,
        timeout: const Duration(milliseconds: 30),
      );
      addTearDown(tips.dispose);
      await tips.load();
      expect(tips.phase, TipJarPhase.unavailable);
      expect(tips.unavailableReason, contains('did not answer'));
    });

    test('a successful consumable purchase is completed and thanked', () async {
      final store = FakeTipStore();
      addTearDown(store.close);
      final tips = TipJar(store: store);
      addTearDown(tips.dispose);
      await tips.start();
      await tips.load();
      final bought = tips.buy(tipMediumId);
      await Future<void>.delayed(Duration.zero);
      expect(tips.phase, TipJarPhase.purchasing);
      expect(store.buys, [tipMediumId]);
      final event = store.event(
        productId: tipMediumId,
        status: TipPurchaseStatus.purchased,
        pendingComplete: true,
      );
      store.emit(event);
      await bought;
      await Future<void>.delayed(Duration.zero);
      expect(tips.phase, TipJarPhase.thankYou);
      expect(store.completed, hasLength(1));
      expect(store.completed.single.productId, tipMediumId);
    });

    test('cancellation returns to the tiers with no error', () async {
      final store = FakeTipStore();
      addTearDown(store.close);
      final tips = TipJar(store: store);
      addTearDown(tips.dispose);
      await tips.load();
      unawaited(tips.buy(tipSmallId));
      await Future<void>.delayed(Duration.zero);
      store.emit(
        store.event(productId: tipSmallId, status: TipPurchaseStatus.canceled),
      );
      await Future<void>.delayed(Duration.zero);
      expect(tips.phase, TipJarPhase.ready);
      expect(tips.error, isNull);
      expect(store.completed, isEmpty);
    });

    test(
      'a store error is shown, and a pending complete is still finished',
      () async {
        final store = FakeTipStore();
        addTearDown(store.close);
        final tips = TipJar(store: store);
        addTearDown(tips.dispose);
        await tips.load();
        unawaited(tips.buy(tipLargeId));
        await Future<void>.delayed(Duration.zero);
        store.emit(
          store.event(
            productId: tipLargeId,
            status: TipPurchaseStatus.error,
            pendingComplete: true,
            errorMessage: 'Billing unavailable',
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(tips.phase, TipJarPhase.ready);
        expect(tips.error, 'Billing unavailable');
        expect(store.completed, hasLength(1));
      },
    );

    test('buyConsumable refused: error, still ready', () async {
      final store = FakeTipStore(buyStarts: false);
      addTearDown(store.close);
      final tips = TipJar(store: store);
      addTearDown(tips.dispose);
      await tips.load();
      await tips.buy(tipSmallId);
      expect(tips.phase, TipJarPhase.ready);
      expect(tips.error, contains('could not start'));
    });

    test('NoTipStore is unavailable', () async {
      final tips = TipJar(store: const NoTipStore());
      addTearDown(tips.dispose);
      await tips.load();
      expect(tips.phase, TipJarPhase.unavailable);
    });
  });

  group('tip jar sheet', () {
    Future<FakeTipStore> open(WidgetTester tester, FakeTipStore store) async {
      usePhoneSize(tester);
      await makeTestApp(tester, tipStore: store);
      usePhone(fakePhone(manufacturer: 'Google'));
      await pumpScreen(tester, const SettingsScreen(), inScaffold: true);
      await reveal(tester, find.text('Support Fall Line'));
      await tester.tap(find.text('Support Fall Line'));
      await settle(tester);
      return store;
    }

    testWidgets('settings row opens the sheet with store prices', (
      tester,
    ) async {
      final store = FakeTipStore(
        catalog: FakeTipStore.pricedTips(
          small: 'US\$1.99',
          medium: 'US\$4.99',
          large: 'US\$9.99',
        ),
      );
      addTearDown(store.close);
      await open(tester, store);
      expect(find.text('Support Fall Line'), findsWidgets);
      expect(
        find.textContaining('no paywalls and no subscriptions'),
        findsOneWidget,
      );
      expect(find.text('Hot Chocolate'), findsOneWidget);
      expect(find.text('Après Pint'), findsOneWidget);
      expect(find.text('Lift Pass'), findsOneWidget);
      expect(find.text('US\$1.99'), findsOneWidget);
      expect(find.text('US\$4.99'), findsOneWidget);
      expect(find.text('US\$9.99'), findsOneWidget);
      expect(find.textContaining('£2'), findsNothing);
      expect(find.textContaining('Buy Me a Coffee'), findsNothing);
      expect(find.textContaining('ko-fi'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('unavailable store: honest message, no payment link', (
      tester,
    ) async {
      final store = FakeTipStore(available: false);
      addTearDown(store.close);
      await open(tester, store);
      expect(find.text('Tips are not available right now'), findsOneWidget);
      expect(find.textContaining('Fall Line stays free'), findsOneWidget);
      expect(find.text('Hot Chocolate'), findsNothing);
      expect(find.textContaining('http'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('buying a tier shows pending, then thank-you, and completes', (
      tester,
    ) async {
      final store = FakeTipStore();
      addTearDown(store.close);
      await open(tester, store);
      await tester.tap(find.text('Hot Chocolate'));
      await tester.pump();
      expect(store.buys, [tipSmallId]);
      expect(find.text('Waiting for the store…'), findsOneWidget);
      store.emit(
        store.event(
          productId: tipSmallId,
          status: TipPurchaseStatus.purchased,
          pendingComplete: true,
        ),
      );
      await settle(tester);
      expect(find.text('Thank you'), findsOneWidget);
      expect(store.completed, hasLength(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('cancelling a purchase leaves the tiers, with no error', (
      tester,
    ) async {
      final store = FakeTipStore();
      addTearDown(store.close);
      await open(tester, store);
      await tester.tap(find.text('Après Pint'));
      await tester.pump();
      store.emit(
        store.event(productId: tipMediumId, status: TipPurchaseStatus.canceled),
      );
      await settle(tester);
      expect(find.text('Hot Chocolate'), findsOneWidget);
      expect(find.text('Could not complete that tip'), findsNothing);
      expect(find.text('Thank you'), findsNothing);
    });

    testWidgets('a purchase error is shown on the sheet', (tester) async {
      final store = FakeTipStore();
      addTearDown(store.close);
      await open(tester, store);
      await tester.tap(find.text('Lift Pass'));
      await tester.pump();
      store.emit(
        store.event(
          productId: tipLargeId,
          status: TipPurchaseStatus.error,
          errorMessage: 'Card declined',
        ),
      );
      await settle(tester);
      expect(find.text('Could not complete that tip'), findsOneWidget);
      expect(find.text('Card declined'), findsOneWidget);
    });

    testWidgets('the sheet itself builds from the app scope', (tester) async {
      usePhoneSize(tester);
      final store = FakeTipStore();
      addTearDown(store.close);
      await makeTestApp(tester, tipStore: store);
      await pumpScreen(
        tester,
        Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () => showTipJarSheet(context),
                child: const Text('Open'),
              ),
            );
          },
        ),
      );
      await tester.tap(find.text('Open'));
      await settle(tester);
      expect(find.byType(TipJarSheet), findsOneWidget);
    });
  });
}
