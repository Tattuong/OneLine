class IapConstants {
  IapConstants._();
  static const productPrefix = 'ol';
  static const remoteConfigUrl = 'https://api2.blwsmartware.net/R244.json';
  static const configTimeout = Duration(seconds: 10);
  static const coinPackIds = [
    'ol_pack_1',
    'ol_pack_2',
    'ol_pack_3',
    'ol_pack_4',
    'ol_pack_5',
    'ol_pack_6',
    'ol_pack_7',
    'ol_pack_8',
    'ol_pack_9',
    'ol_pack_10',
  ];
  static const removeAdsProductId = 'ol_remove_ads';
  static List<String> get allProductIds => [...coinPackIds, removeAdsProductId];
  static const coinPackAmounts = [
    50,
    100,
    200,
    350,
    500,
    750,
    1000,
    1500,
    2200,
    3000,
  ];
  static int coinsForProduct(String productId) {
    final i = coinPackIds.indexOf(productId);
    return i < 0 ? 0 : coinPackAmounts[i];
  }

  static const dailyLoginReward = 12;
  static const lineReward = 6;
  static const replayReward = 4;
  static const maxDayRewards = 12;
  static const firstPurchaseBonusPercent = 50;
  static const weeklyDealBonusPercent = 30;
  static const spinPrizes = [
    (5, 35),
    (10, 28),
    (15, 18),
    (25, 12),
    (50, 5),
    (100, 2),
  ];
  static int bonusCoinsForPack(
    int index, {
    required bool isFirstPurchase,
    required bool isHotDeal,
  }) {
    if (index < 0 || index >= coinPackAmounts.length) return 0;
    final base = coinPackAmounts[index];
    return (isFirstPurchase
            ? (base * firstPurchaseBonusPercent / 100).round()
            : 0) +
        (isHotDeal ? (base * weeklyDealBonusPercent / 100).round() : 0);
  }
}
