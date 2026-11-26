import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:characters/characters.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/line_entry.dart';
import '../../models/shop_item.dart';
import '../constants/iap_constants.dart';

/// A single committed JSON document keeps journal, wallet and purchase receipts
/// consistent if the app is killed between writes. Original preferences are
/// backed up before migration and are never cleared.
class AppStore extends ChangeNotifier {
  static const stateKey = 'ol_recovered_state_v1';
  static const backupKey = 'ol_original_preferences_backup_v1';
  final SharedPreferences prefs;
  final DateTime Function() clock;
  Map<String, dynamic> _data;
  Future<void> _queue = Future.value();
  bool unlocked = false;

  AppStore._(this.prefs, this.clock, this._data);

  static Future<AppStore> load({
    SharedPreferences? preferences,
    DateTime Function()? now,
  }) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final raw = prefs.getString(stateKey);
    if (raw != null) {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> || decoded['schema'] != 1) {
        throw const FormatException('This journal needs a newer app version.');
      }
      _validateEntries(decoded['entries']);
      return AppStore._(prefs, now ?? DateTime.now, decoded);
    }
    final originals = <String, dynamic>{};
    for (final key in prefs.getKeys().where((key) => key.startsWith('ol_'))) {
      if (key != backupKey) originals[key] = prefs.get(key);
    }
    if (!prefs.containsKey(backupKey) &&
        !await prefs.setString(backupKey, jsonEncode(originals))) {
      throw StateError('Could not back up the existing journal.');
    }
    final legacyEntries = prefs.getString('ol_entries');
    final entries = legacyEntries == null
        ? <dynamic>[]
        : jsonDecode(legacyEntries);
    _validateEntries(entries);
    final data = <String, dynamic>{
      'schema': 1,
      'entries': entries,
      'coins': prefs.getInt('ol_coins') ?? 0,
      'owned': prefs.getStringList('ol_owned_items') ?? <String>[],
      'enabled': prefs.getStringList('ol_enabled_items'),
      'theme': prefs.getString('ol_active_theme') ?? 'theme_default',
      'background': prefs.getString('ol_active_background') ?? 'bg_default',
      'skin': prefs.getString('ol_active_skin') ?? 'skin_default',
      'processed': prefs.getStringList('ol_processed_purchases') ?? <String>[],
      'firstPurchaseUsed':
          prefs.getBool('ol_first_purchase_bonus_used') ?? false,
      'daily': prefs.getString('ol_last_daily_reward'),
      'spin': prefs.getString('ol_last_spin_date'),
      'rewardDate': prefs.getString('ol_day_reward_date'),
      'rewardCount': prefs.getInt('ol_day_reward_count') ?? 0,
      'loginStreak': prefs.getInt('ol_login_streak') ?? 0,
      'lastStreak': prefs.getString('ol_last_streak_date'),
      'pinHash': prefs.getString('ol_pin_hash'),
      'lock': prefs.getBool('ol_lock_on') ?? false,
      'bio': prefs.getBool('ol_bio_on') ?? false,
      'reminders': prefs.getBool('ol_reminders') ?? false,
      'onboarded': prefs.getBool('ol_onboarded') ?? false,
      'mode': prefs.getString('ol_theme_mode') ?? 'light',
    };
    if (prefs.getBool('ol_remove_ads') == true) {
      (data['owned'] as List).add('remove_ads');
    }
    if (!await prefs.setString(stateKey, jsonEncode(data))) {
      throw StateError('Could not save the recovered journal.');
    }
    return AppStore._(prefs, now ?? DateTime.now, data);
  }

  static void _validateEntries(dynamic entries) {
    if (entries is! List) {
      throw const FormatException(
        'The original journal format is not recognized.',
      );
    }
    for (final entry in entries) {
      LineEntry.fromJson(Map<String, dynamic>.from(entry as Map));
    }
  }

  DateTime get now => clock();
  String get todayKey => LineEntry.keyOf(now);
  List<LineEntry> get entries {
    final result = (_data['entries'] as List)
        .map(
          (entry) =>
              LineEntry.fromJson(Map<String, dynamic>.from(entry as Map)),
        )
        .toList();
    result.sort((a, b) => b.dateKey.compareTo(a.dateKey));
    return result;
  }

  LineEntry? entryOn(DateTime date) {
    final key = LineEntry.keyOf(date);
    for (final entry in entries) {
      if (entry.dateKey == key) return entry;
    }
    return null;
  }

  LineEntry? get today => entryOn(now);
  int get coins => (_data['coins'] as num).toInt();
  Set<String> get owned => Set<String>.from(_data['owned'] as List);
  bool owns(String id) =>
      const ['theme_default', 'bg_default', 'skin_default'].contains(id) ||
      owned.contains(id);
  bool feature(String id) {
    final enabled = _data['enabled'];
    return owns(id) && (enabled == null || (enabled as List).contains(id));
  }

  int get maxChars => feature('feat_longer_line') ? 90 : 60;
  bool get removeAds => owns('remove_ads');
  String get activeTheme => _data['theme'] as String;
  String get activeBackground => _data['background'] as String;
  String get activeSkin => _data['skin'] as String;
  bool get onboarded => _data['onboarded'] == true;
  bool get lockOn => _data['lock'] == true;
  bool get biometricOn => _data['bio'] == true;
  bool get remindersOn => _data['reminders'] == true;
  bool get darkMode => _data['mode'] == 'dark';
  bool get dailyClaimed => _data['daily'] == todayKey;
  bool get spunToday => _data['spin'] == todayKey;
  bool get firstPurchaseAvailable => _data['firstPurchaseUsed'] != true;

  int get streak {
    var cursor = DateTime(now.year, now.month, now.day);
    if (entryOn(cursor) == null) {
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    var count = 0;
    while (entryOn(cursor) != null) {
      count++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return count;
  }

  Future<T> _commit<T>(T Function(Map<String, dynamic>) change) {
    final completer = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        final next = jsonDecode(jsonEncode(_data)) as Map<String, dynamic>;
        final result = change(next);
        if (!await prefs.setString(stateKey, jsonEncode(next))) {
          throw StateError('Could not save. Please try again.');
        }
        _data = next;
        notifyListeners();
        completer.complete(result);
      } catch (error, stack) {
        completer.completeError(error, stack);
      }
    });
    return completer.future;
  }

  int _reward(Map<String, dynamic> data, int base) {
    if (data['rewardDate'] != todayKey) {
      data['rewardDate'] = todayKey;
      data['rewardCount'] = 0;
    }
    if ((data['rewardCount'] as int) >= IapConstants.maxDayRewards) return 0;
    final amount = base * (feature('feat_double_coins') ? 2 : 1);
    data['rewardCount'] = (data['rewardCount'] as int) + 1;
    data['coins'] = (data['coins'] as int) + amount;
    return amount;
  }

  Future<int> saveEntry(LineEntry entry) => _commit((data) {
    final trimmed = entry.text.trim();
    if (trimmed.isEmpty || trimmed.characters.length > maxChars) {
      throw FormatException('Write between 1 and $maxChars characters.');
    }
    final list = data['entries'] as List;
    final index = list.indexWhere((e) => e['dateKey'] == entry.dateKey);
    final saved = LineEntry(
      dateKey: entry.dateKey,
      text: trimmed,
      moodId: entry.moodId,
      photoPath: entry.photoPath,
      updatedAt: now.millisecondsSinceEpoch,
      extra: entry.extra,
    ).toJson();
    if (index < 0) {
      list.add(saved);
    } else {
      list[index] = saved;
    }
    return index < 0 ? _reward(data, IapConstants.lineReward) : 0;
  });

  Future<void> deleteEntry(String dateKey) => _commit((data) {
    (data['entries'] as List).removeWhere((e) => e['dateKey'] == dateKey);
  });

  Future<int> claimDaily() => _commit((data) {
    if (data['daily'] == todayKey) return 0;
    final yesterday = LineEntry.keyOf(
      DateTime(now.year, now.month, now.day - 1),
    );
    final oldStreak = data['loginStreak'] as int;
    final streak = data['lastStreak'] == yesterday ? oldStreak + 1 : 1;
    data['lastStreak'] = todayKey;
    data['loginStreak'] = streak;
    data['daily'] = todayKey;
    final amount =
        (IapConstants.dailyLoginReward + (streak.clamp(1, 7) - 1) * 3) *
        (feature('feat_double_coins') ? 2 : 1);
    data['coins'] = (data['coins'] as int) + amount;
    return amount;
  });

  Future<int> spin({Random? random}) => _commit((data) {
    if (data['spin'] == todayKey) return 0;
    var roll = (random ?? Random.secure()).nextInt(100);
    var amount = IapConstants.spinPrizes.first.$1;
    for (final prize in IapConstants.spinPrizes) {
      roll -= prize.$2;
      if (roll < 0) {
        amount = prize.$1;
        break;
      }
    }
    amount *= feature('feat_double_coins') ? 2 : 1;
    data['spin'] = todayKey;
    data['coins'] = (data['coins'] as int) + amount;
    return amount;
  });

  Future<bool> buyItem(String id) => _commit((data) {
    final item = shopItem(id);
    if (item == null || owns(id)) return item != null;
    if (coins < item.price) return false;
    data['coins'] = coins - item.price;
    (data['owned'] as List).add(id);
    if (data['enabled'] != null && id.startsWith('feat_')) {
      (data['enabled'] as List).add(id);
    }
    _select(data, item);
    return true;
  });

  void _select(Map<String, dynamic> data, ShopItem item) {
    final key = switch (item.category) {
      ShopCategory.ink => 'theme',
      ShopCategory.paper => 'background',
      ShopCategory.stroke => 'skin',
      ShopCategory.more => null,
    };
    if (key != null) data[key] = item.id;
  }

  Future<void> selectItem(ShopItem item) => _commit((data) {
    if (owns(item.id)) _select(data, item);
  });

  Future<void> resetLook() => _commit((data) {
    data['theme'] = 'theme_default';
    data['background'] = 'bg_default';
    data['skin'] = 'skin_default';
  });

  /// Called only for store-confirmed purchased/restored events, before consuming
  /// or acknowledging. Recording the ID and credit is one persistent commit.
  Future<int> fulfillPurchase({
    required String transactionId,
    required String productId,
  }) => _commit((data) {
    if (transactionId.isEmpty) throw ArgumentError('Missing transaction ID');
    final processed = data['processed'] as List;
    if (processed.contains(transactionId)) return 0;
    if (productId == IapConstants.removeAdsProductId) {
      if (!(data['owned'] as List).contains('remove_ads')) {
        (data['owned'] as List).add('remove_ads');
      }
      processed.add(transactionId);
      return 0;
    }
    final index = IapConstants.coinPackIds.indexOf(productId);
    if (index < 0) throw ArgumentError('Unrecognized product');
    final first = data['firstPurchaseUsed'] != true;
    final base = IapConstants.coinPackAmounts[index];
    final week = now.difference(DateTime(now.year)).inDays ~/ 7;
    final bonus = IapConstants.bonusCoinsForPack(
      index,
      isFirstPurchase: first,
      isHotDeal: index == week % 10,
    );
    final amount = base + bonus;
    data['coins'] = (data['coins'] as int) + amount;
    data['firstPurchaseUsed'] = true;
    processed.add(transactionId);
    return amount;
  });

  Future<int> rewardReplay() =>
      _commit((data) => _reward(data, IapConstants.replayReward));
  Future<void> setFeatureEnabled(String id, bool enabled) => _commit((data) {
    if (!id.startsWith('feat_') || !owns(id)) {
      throw ArgumentError('This feature has not been unlocked.');
    }
    final selected = data['enabled'] == null
        ? owned.where((value) => value.startsWith('feat_')).toSet()
        : Set<String>.from(data['enabled'] as List);
    if (enabled) {
      selected.add(id);
    } else {
      selected.remove(id);
    }
    data['enabled'] = selected.toList();
  });
  Future<void> completeOnboarding() => _commit((data) {
    data['onboarded'] = true;
  });
  Future<void> setReminders(bool value) => _commit((data) {
    data['reminders'] = value;
  });
  Future<void> setDarkMode(bool value) => _commit((data) {
    data['mode'] = value ? 'dark' : 'light';
  });
  Future<void> setBiometric(bool value) => _commit((data) {
    data['bio'] = value;
  });

  static String pinHash(String pin) =>
      sha256.convert(utf8.encode('oneline.pin.v1:$pin')).toString();

  Future<void> setPin(String pin) async {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw const FormatException('Use a 4-digit PIN.');
    }
    await _commit((data) {
      data['pinHash'] = pinHash(pin);
      data['lock'] = true;
    });
    unlocked = true;
  }

  bool verifyPin(String pin) {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) return false;
    final stored = _data['pinHash'];
    // The old salt and hash implementation survive in the AAB. Keep support
    // for separators in earlier builds until a real old-device migration is run.
    for (final separator in [':', '|', '']) {
      if (sha256
              .convert(utf8.encode('oneline.pin.v1$separator$pin'))
              .toString() ==
          stored) {
        unlocked = true;
        notifyListeners();
        return true;
      }
    }
    return false;
  }

  Future<void> disableLock() => _commit((data) {
    data['lock'] = false;
    data['bio'] = false;
    data['pinHash'] = null;
  });

  void lock() {
    if (!lockOn) return;
    unlocked = false;
    notifyListeners();
  }

  void unlockBiometric() {
    unlocked = true;
    notifyListeners();
  }

  String exportYear(int year) => entries.reversed
      .where((entry) => entry.date.year == year)
      .map((entry) {
        final date = entry.dateKey;
        final text = entry.text;
        return '$date  $text';
      })
      .join('\n');
}
