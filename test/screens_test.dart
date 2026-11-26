import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one_line/core/services/app_store.dart';
import 'package:one_line/main.dart';
import 'package:one_line/screens/compose_screen.dart';
import 'package:one_line/screens/lock_screen.dart';
import 'package:one_line/screens/month_screen.dart';
import 'package:one_line/screens/onboarding_screen.dart';
import 'package:one_line/screens/replay_screen.dart';
import 'package:one_line/screens/settings_screen.dart';
import 'package:one_line/screens/shop_screen.dart';

const sentence = 'The sky felt close enough to touch today.';

Future<AppStore> fixture({bool empty = false, bool month = false}) async {
  final now = month ? DateTime(2026, 5, 14, 12) : DateTime(2026, 9, 7, 12);
  final entries = month
      ? [
          for (var day = 1; day <= 14; day++)
            {
              'dateKey': '2026-05-${day.toString().padLeft(2, '0')}',
              'text': 'A little moment, remembered.',
              'moodId': ['coral', 'navy', 'fog', 'charcoal'][(day - 1) % 4],
              'updatedAt': 0,
            },
        ]
      : [
          {
            'dateKey': '2026-09-07',
            'text': sentence,
            'moodId': 'navy',
            'photoPath': 'demo:sunset',
            'updatedAt': 0,
          },
        ];
  SharedPreferences.setMockInitialValues({
    'ol_active_theme': month ? 'theme_mint' : 'theme_default',
    'ol_onboarded': true,
    'ol_coins': empty ? 0 : 600,
    'ol_owned_items': empty ? <String>[] : ['theme_mint', 'theme_peach'],
    'ol_entries': jsonEncode(empty ? [] : entries),
  });
  return AppStore.load(now: () => now);
}

void viewport(WidgetTester tester, {double width = 393}) {
  tester.view.physicalSize = Size(width, 699);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.view.resetPadding();
  });
}

Future<void> show(WidgetTester tester, AppStore store, {Widget? home}) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: const Key('preview'),
      child: OneLineApp(store: store, home: home),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons');
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    for (final font in ['PlayfairDisplay', 'Outfit']) {
      final loader = FontLoader(font);
      loader.addFont(rootBundle.load('assets/fonts/$font.ttf'));
      await loader.load();
    }
  });

  testWidgets(
    'a new user can write, save and reopen today without demo content',
    (tester) async {
      viewport(tester);
      final store = await fixture(empty: true);
      await show(tester, store);
      expect(find.text(sentence), findsNothing);
      expect(find.text("Write today's line"), findsOneWidget);
      await tester.tap(find.byKey(const Key('write-line')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('line-text')),
        'A warm cup before sunrise.',
      );
      await tester.tap(find.byKey(const Key('save-line')));
      await tester.pumpAndSettle();
      expect(store.today!.text, 'A warm cup before sunrise.');
      expect(store.coins, 6);
      expect(find.text('A warm cup before sunrise.'), findsOneWidget);
      await tester.tap(find.text('Edit today'));
      await tester.pumpAndSettle();
      expect(find.text('A warm cup before sunrise.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('editor rejects an over-limit line without losing the draft', (
    tester,
  ) async {
    viewport(tester);
    final store = await fixture(empty: true);
    await show(tester, store, home: ComposeScreen(date: store.now));
    final text = List.filled(61, 'a').join();
    await tester.enterText(find.byKey(const Key('line-text')), text);
    await tester.tap(find.byKey(const Key('save-line')));
    await tester.pumpAndSettle();
    expect(find.text('Write between 1 and 60 characters.'), findsOneWidget);
    expect(store.entries, isEmpty);
    expect(find.text(text), findsOneWidget);
  });

  testWidgets(
    'daily star reward updates the visible balance and disables re-claim',
    (tester) async {
      viewport(tester);
      final store = await fixture();
      await show(tester, store, home: const ShopScreen());
      await tester.tap(find.text('Daily'));
      await tester.pumpAndSettle();
      expect(store.coins, 612);
      expect(find.text('612'), findsOneWidget);
      expect(find.byTooltip('Daily stars claimed'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('app lock covers the active route and accepts the saved PIN', (
    tester,
  ) async {
    viewport(tester);
    final store = await fixture();
    await store.setPin('0472');
    store.lock();
    await show(tester, store, home: const ShopScreen());
    expect(find.byType(LockScreen), findsOneWidget);
    await tester.enterText(find.byKey(const Key('unlock-pin')), '0472');
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(store.unlocked, true);
    expect(find.byType(LockScreen), findsNothing);
    expect(find.text('Ink Shop'), findsOneWidget);
  });

  for (final name in [
    'home',
    'compose',
    'month',
    'shop',
    'replay',
    'settings',
    'lock',
  ]) {
    testWidgets('render $name', (tester) async {
      viewport(tester);
      final store = await fixture(month: name == 'month');
      final Widget? screen = switch (name) {
        'compose' => ComposeScreen(date: store.now),
        'month' => const MonthScreen(),
        'shop' => const ShopScreen(),
        'replay' => const ReplayScreen(),
        'settings' => const SettingsScreen(),
        'lock' => const LockScreen(),
        _ => null,
      };
      await show(tester, store, home: screen);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('preview')),
        matchesGoldenFile('../previews/$name.png'),
      );
    });
  }

  testWidgets('main views have no layout overflows on a narrow phone', (
    tester,
  ) async {
    viewport(tester, width: 320);
    final store = await fixture();
    for (final screen in [
      const ShopScreen(),
      const MonthScreen(),
      const SettingsScreen(),
      const ReplayScreen(),
      const OnboardingScreen(),
      ComposeScreen(date: store.now),
    ]) {
      await show(tester, store, home: screen);
      expect(
        tester.takeException(),
        isNull,
        reason: screen.runtimeType.toString(),
      );
    }
  });
}
