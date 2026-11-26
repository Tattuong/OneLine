import 'dart:convert';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:one_line/core/constants/iap_constants.dart';
import 'package:one_line/core/services/app_store.dart';
import 'package:one_line/core/services/iap_config_service.dart';
import 'package:one_line/core/services/storage_service.dart';
import 'package:one_line/models/line_entry.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixed = DateTime(2026, 9, 7, 12);
  Future<AppStore> load([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    return AppStore.load(now: () => fixed);
  }

  LineEntry line(String text, {String date = '2026-09-07'}) =>
      LineEntry(dateKey: date, text: text, updatedAt: 1234);

  test('a fresh install has no demo journal, money or purchases', () async {
    final store = await load();
    expect(store.entries, isEmpty);
    expect(store.coins, 0);
    expect(store.owned, isEmpty);
    expect(store.onboarded, false);
  });

  test(
    'migrates legacy journal, unknown fields, wallet, photos and unlocks without clearing originals',
    () async {
      final original = jsonEncode([
        {
          'dateKey': '2026-09-07',
          'text': 'A small, good day.',
          'moodId': 'coral',
          'photoPath': '/old/device/photo.jpg',
          'updatedAt': 1234,
          'futureField': 'keep me',
        },
      ]);
      final store = await load({
        'ol_entries': original,
        'ol_coins': 600,
        'ol_owned_items': ['theme_mint', 'feat_longer_line'],
        'ol_active_theme': 'theme_mint',
        'ol_onboarded': true,
        'ol_processed_purchases': ['old-order'],
      });
      expect(store.today!.text, 'A small, good day.');
      expect(store.today!.photoPath, '/old/device/photo.jpg');
      expect(store.today!.extra['futureField'], 'keep me');
      expect(store.coins, 600);
      expect(store.activeTheme, 'theme_mint');
      expect(store.maxChars, 90);
      expect(store.prefs.getString('ol_entries'), original);
      final backup = jsonDecode(store.prefs.getString(AppStore.backupKey)!);
      expect(backup['ol_coins'], 600);
      expect(
        await store.fulfillPurchase(
          transactionId: 'old-order',
          productId: 'ol_pack_1',
        ),
        0,
      );
    },
  );

  test(
    'malformed legacy journal is preserved and never silently replaced',
    () async {
      SharedPreferences.setMockInitialValues({
        'ol_entries': '{broken',
        'ol_coins': 85,
      });
      await expectLater(AppStore.load(), throwsFormatException);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('ol_entries'), '{broken');
      expect(prefs.containsKey(AppStore.stateKey), false);
      expect(jsonDecode(prefs.getString(AppStore.backupKey)!)['ol_coins'], 85);
    },
  );

  test(
    'saving then editing the same day earns the writing reward only once',
    () async {
      final store = await load();
      expect(await store.saveEntry(line('A quiet morning.')), 6);
      expect(await store.saveEntry(line('A quiet morning, remembered.')), 0);
      expect(store.entries.length, 1);
      expect(store.coins, 6);
      final reopened = await AppStore.load(now: () => fixed);
      expect(reopened.today!.text, 'A quiet morning, remembered.');
      expect(reopened.coins, 6);
    },
  );

  test(
    'character limit counts emoji graphemes and rejects empty entries',
    () async {
      final store = await load();
      await expectLater(store.saveEntry(line('  ')), throwsFormatException);
      await store.saveEntry(line(List.filled(60, '👨‍👩‍👧‍👦').join()));
      await expectLater(
        store.saveEntry(line(List.filled(61, '👨‍👩‍👧‍👦').join())),
        throwsFormatException,
      );
      expect(store.entries.length, 1);
    },
  );

  test('concurrent daily claims award exactly one reward', () async {
    final store = await load();
    final rewards = await Future.wait(
      List.generate(12, (_) => store.claimDaily()),
    );
    expect(rewards.where((value) => value > 0).length, 1);
    expect(store.coins, 12);
    expect(await store.claimDaily(), 0);
  });

  test(
    'daily streak advances using calendar dates, including a year boundary',
    () async {
      SharedPreferences.setMockInitialValues({
        'ol_last_daily_reward': '2026-12-31',
        'ol_last_streak_date': '2026-12-31',
        'ol_login_streak': 2,
      });
      final store = await AppStore.load(now: () => DateTime(2027, 1, 1, 0, 1));
      expect(await store.claimDaily(), 18);
      expect(store.coins, 18);
    },
  );

  test('concurrent spins award a single weighted prize', () async {
    final store = await load();
    final rewards = await Future.wait(
      List.generate(8, (_) => store.spin(random: Random(1))),
    );
    expect(rewards.where((value) => value > 0).length, 1);
    expect(
      IapConstants.spinPrizes.map((prize) => prize.$1),
      contains(store.coins),
    );
  });

  test('concurrent purchases cannot spend the balance below zero', () async {
    final store = await load({'ol_coins': 220});
    final results = await Future.wait([
      store.buyItem('theme_dusk'),
      store.buyItem('feat_longer_line'),
    ]);
    expect(results.where((value) => value).length, 1);
    expect(store.coins, 0);
    expect(store.owned.length, 1);
  });

  test(
    'a duplicate store transaction stays idempotent across app restarts',
    () async {
      final store = await load();
      final amount = await store.fulfillPurchase(
        transactionId: 'order-1',
        productId: 'ol_pack_10',
      );
      expect(amount, greaterThanOrEqualTo(4500));
      final reopened = await AppStore.load(now: () => fixed);
      expect(
        await reopened.fulfillPurchase(
          transactionId: 'order-1',
          productId: 'ol_pack_10',
        ),
        0,
      );
      expect(reopened.coins, amount);
    },
  );

  test(
    'unknown products and missing transaction IDs never credit stars',
    () async {
      final store = await load();
      await expectLater(
        store.fulfillPurchase(transactionId: 'x', productId: 'wrong_pack'),
        throwsArgumentError,
      );
      await expectLater(
        store.fulfillPurchase(transactionId: '', productId: 'ol_pack_1'),
        throwsArgumentError,
      );
      expect(store.coins, 0);
      // A rejected transaction does not poison the commit queue.
      expect(await store.claimDaily(), 12);
    },
  );

  test('remove ads restoration does not create currency', () async {
    final store = await load();
    await store.fulfillPurchase(
      transactionId: 'ad-order',
      productId: 'ol_remove_ads',
    );
    expect(store.removeAds, true);
    expect(store.coins, 0);
  });

  test('PIN survives reopening and is never stored as plain text', () async {
    final store = await load();
    await store.setPin('1234');
    store.lock();
    expect(store.verifyPin('5678'), false);
    final reopened = await AppStore.load(now: () => fixed);
    expect(reopened.lockOn, true);
    expect(reopened.unlocked, false);
    expect(reopened.verifyPin('1234'), true);
    final saved = jsonDecode(reopened.prefs.getString(AppStore.stateKey)!);
    expect(saved['pinHash'], isNot('1234'));
  });

  test(
    'legacy PIN and separately stored remove-ads flag are preserved',
    () async {
      final store = await load({
        'ol_pin_hash': AppStore.pinHash('0472'),
        'ol_lock_on': true,
        'ol_bio_on': true,
        'ol_remove_ads': true,
      });
      expect(store.verifyPin('0472'), true);
      expect(store.biometricOn, true);
      expect(store.removeAds, true);
    },
  );

  test('current streak and export use chronological journal dates', () async {
    final store = await load();
    for (final day in ['2026-09-05', '2026-09-06', '2026-09-07']) {
      await store.saveEntry(line('A memory.', date: day));
    }
    expect(store.streak, 3);
    expect(store.exportYear(2026).split('\n').first, startsWith('2026-09-05'));
    await store.deleteEntry('2026-09-06');
    expect(store.streak, 1);
  });

  test(
    'owned features can be turned on and off without another charge',
    () async {
      final store = await load({
        'ol_owned_items': ['feat_longer_line', 'feat_mood_plus'],
        'ol_enabled_items': ['feat_mood_plus'],
        'ol_coins': 600,
      });
      expect(store.maxChars, 60);
      await store.setFeatureEnabled('feat_longer_line', true);
      expect(store.maxChars, 90);
      expect(store.feature('feat_mood_plus'), true);
      await store.setFeatureEnabled('feat_longer_line', false);
      expect(store.maxChars, 60);
      expect(store.coins, 600);
      await expectLater(
        store.setFeatureEnabled('feat_export', true),
        throwsArgumentError,
      );
    },
  );

  test(
    'all ten supplied Play product IDs and original package config are retained',
    () {
      expect(
        IapConstants.coinPackIds,
        List.generate(10, (index) {
          final n = index + 1;
          return 'ol_pack_$n';
        }),
      );
      expect(
        IapConstants.remoteConfigUrl,
        'https://api2.blwsmartware.net/R244.json',
      );
    },
  );

  test(
    'remote config only uses disable and keeps cached flag when offline',
    () async {
      await load();
      await StorageService.instance.init();
      final config = IapConfigService(
        client: MockClient((request) async {
          expect(request.url.toString(), IapConstants.remoteConfigUrl);
          expect(request.method, 'GET');
          expect(request.body, isEmpty);
          return http.Response(
            '{"disable":1,"id":"unrelated","coins":99999}',
            200,
          );
        }),
      );
      await config.fetch();
      expect(config.isBillingDisabled, true);
      final offline = IapConfigService(
        client: MockClient((_) async => throw Exception('offline')),
      );
      await offline.fetch();
      expect(offline.isBillingDisabled, true);
    },
  );
}
