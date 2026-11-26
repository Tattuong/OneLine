import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../core/constants/iap_constants.dart';
import '../models/shop_item.dart';
import '../widgets/ink_ui.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  ShopCategory _category = ShopCategory.ink;
  String? _busy;
  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final store = scope.store;
    final accent = Theme.of(context).colorScheme.primary;
    final items = shopCatalog.where((item) => item.category == _category);
    return InkPage(
      waves: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 18, 0),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 4),
                Expanded(child: Text('Ink Shop', style: serif(30))),
                CoinChip(store: store, onTap: () => showStarPacks(context)),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(61, 0, 18, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Paper, ink, and a little more room.',
                style: TextStyle(
                  color: muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final category in ShopCategory.values)
                  Builder(
                    builder: (context) {
                      final selected = _category == category;
                      final icon = switch (category) {
                        ShopCategory.ink => Icons.palette_outlined,
                        ShopCategory.paper => Icons.image_outlined,
                        ShopCategory.stroke => Icons.circle_outlined,
                        ShopCategory.more => Icons.extension_outlined,
                      };
                      final title = switch (category) {
                        ShopCategory.ink => 'Ink',
                        ShopCategory.paper => 'Paper',
                        ShopCategory.stroke => 'Stroke',
                        ShopCategory.more => 'More',
                      };
                      return Semantics(
                        selected: selected,
                        button: true,
                        label: title,
                        child: InkWell(
                          key: Key('shop-${category.name}'),
                          onTap: () => setState(() => _category = category),
                          borderRadius: BorderRadius.circular(24),
                          child: Column(
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: selected
                                      ? accent
                                      : Theme.of(context).colorScheme.surface,
                                ),
                                child: Icon(
                                  icon,
                                  color: selected ? Colors.white : muted,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                title,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: selected ? null : muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [
                for (final item in items) _item(context, item),
                if (_category != ShopCategory.more)
                  TextButton(
                    onPressed: () async {
                      try {
                        await store.resetLook();
                      } catch (_) {
                        if (context.mounted) {
                          toast(context, 'Could not save your choice.');
                        }
                      }
                    },
                    child: const Text('Use default'),
                  ),
                const SizedBox(height: 14),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(18, 8, 18, 6),
            padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 12,
                  backgroundColor: coral,
                  child: Icon(
                    Icons.star_rounded,
                    size: 19,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 9),
                const Expanded(
                  child: Text(
                    'Earn stars',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),
                _smallButton(
                  'Daily',
                  store.dailyClaimed
                      ? null
                      : () async {
                          try {
                            final amount = await store.claimDaily();
                            if (context.mounted) {
                              toast(
                                context,
                                amount > 0
                                    ? '+$amount stars'
                                    : 'Already claimed today.',
                              );
                            }
                          } catch (_) {
                            if (context.mounted) {
                              toast(context, 'Could not save your reward.');
                            }
                          }
                        },
                  tooltip: store.dailyClaimed
                      ? 'Daily stars claimed'
                      : 'Claim daily stars',
                ),
                const SizedBox(width: 5),
                _smallButton(
                  'Spin',
                  store.spunToday
                      ? null
                      : () async {
                          try {
                            final amount = await store.spin();
                            if (context.mounted) {
                              toast(
                                context,
                                amount > 0
                                    ? 'Spin reward: +$amount stars'
                                    : 'Come back tomorrow.',
                              );
                            }
                          } catch (_) {
                            if (context.mounted) {
                              toast(context, 'Could not save your reward.');
                            }
                          }
                        },
                  tooltip: store.spunToday
                      ? 'Spin claimed today'
                      : 'Daily spin',
                ),
                const SizedBox(width: 5),
                _smallButton(
                  'Buy stars',
                  () => showStarPacks(context),
                  filled: true,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () async {
              await scope.billing.restore();
              if (context.mounted) {
                toast(context, scope.billing.message ?? 'Restore requested.');
              }
            },
            child: const Text(
              'Restore purchases',
              style: TextStyle(fontSize: 16),
            ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _smallButton(
    String text,
    VoidCallback? onTap, {
    bool filled = false,
    String? tooltip,
  }) {
    final child = Text(
      text,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
    );
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 36)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 11),
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    final button = filled
        ? FilledButton(onPressed: onTap, style: style, child: child)
        : OutlinedButton(
            onPressed: onTap,
            style: style.copyWith(
              side: WidgetStatePropertyAll(
                BorderSide(color: coral.withValues(alpha: .18)),
              ),
            ),
            child: child,
          );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }

  Widget _item(BuildContext context, ShopItem item) {
    final store = AppScope.of(context).store;
    final owned = store.owns(item.id);
    final isFeature = item.id.startsWith('feat_');
    final active = switch (item.category) {
      ShopCategory.ink => store.activeTheme == item.id,
      ShopCategory.paper => store.activeBackground == item.id,
      ShopCategory.stroke => store.activeSkin == item.id,
      ShopCategory.more => isFeature ? store.feature(item.id) : owned,
    };
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF30343B)
            : const Color(0xFFFFF9F3),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: active ? accent : Colors.transparent),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: item.colors,
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  item.description,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 13,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 105,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: !owned
                    ? gold
                    : active
                    ? accent.withValues(alpha: .1)
                    : accent,
                foregroundColor: !owned
                    ? const Color(0xFF493700)
                    : active
                    ? accent
                    : Colors.white,
                disabledBackgroundColor: accent.withValues(alpha: .08),
                disabledForegroundColor: accent,
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 13,
                ),
              ),
              onPressed: (active && !isFeature) || _busy != null
                  ? null
                  : () async {
                      setState(() => _busy = item.id);
                      try {
                        if (owned && isFeature) {
                          await store.setFeatureEnabled(item.id, !active);
                        } else if (owned) {
                          await store.selectItem(item);
                        } else if (!await store.buyItem(item.id) &&
                            context.mounted) {
                          toast(
                            context,
                            'Not enough stars. Earn some or buy a pack.',
                          );
                        }
                      } catch (_) {
                        if (context.mounted) {
                          toast(
                            context,
                            'Could not save your purchase. Please try again.',
                          );
                        }
                      } finally {
                        if (mounted) setState(() => _busy = null);
                      }
                    },
              child: Text(
                _busy == item.id
                    ? 'Saving…'
                    : owned && isFeature
                    ? (active ? 'Turn off' : 'Turn on')
                    : active
                    ? (item.id == 'theme_default' ? 'Use default' : 'In use')
                    : owned
                    ? 'Use this'
                    : item.price.toString(),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void showStarPacks(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _StarPacks(),
  );
}

class _StarPacks extends StatelessWidget {
  const _StarPacks();
  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final billing = scope.billing;
    final store = scope.store;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .8,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Get stars', style: serif(30)),
              const SizedBox(height: 10),
              const Text(
                'Paper, ink, and a little more room. You can also earn stars by writing.',
                style: TextStyle(color: muted, fontSize: 15),
              ),
              const SizedBox(height: 18),
              if (billing.loading)
                const Center(child: CircularProgressIndicator()),
              if (!billing.loading &&
                  (!billing.canBuy || billing.products.isEmpty)) ...[
                const Text(
                  'Star packs are unavailable right now. You can still earn stars.',
                ),
                if (billing.supported)
                  TextButton(
                    onPressed: billing.init,
                    child: const Text('Try again'),
                  ),
              ],
              if (billing.canBuy)
                for (final product in billing.products)
                  Builder(
                    builder: (context) {
                      final amount = IapConstants.coinsForProduct(product.id);
                      final label = amount == 0
                          ? 'Remove ads'
                          : '$amount stars';
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          amount == 0
                              ? Icons.do_not_disturb_alt_outlined
                              : Icons.stars_rounded,
                          color: gold,
                        ),
                        title: Text(
                          label,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: amount > 0 && store.firstPurchaseAvailable
                            ? const Text('Includes a 50% first-purchase bonus')
                            : null,
                        trailing: FilledButton(
                          onPressed:
                              billing.pending ||
                                  (amount == 0 && store.removeAds)
                              ? null
                              : () => billing.buy(product),
                          child: Text(product.price),
                        ),
                      );
                    },
                  ),
              if (billing.pending)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text('Waiting for the store…'),
                ),
              if (billing.message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    billing.message!,
                    style: const TextStyle(color: muted),
                  ),
                ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: billing.restore,
                child: const Text('Restore purchases'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
