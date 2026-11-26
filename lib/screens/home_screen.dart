import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_scope.dart';
import '../core/services/app_store.dart';
import '../widgets/ink_ui.dart';
import 'compose_screen.dart';
import 'month_screen.dart';
import 'replay_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

void openScreen(BuildContext context, Widget screen) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    final today = store.today;
    final year = store.now.year;
    return InkPage(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Text('OneLine', style: serif(24)),
        actions: [
          CoinChip(
            store: store,
            onTap: () => openScreen(context, const ShopScreen()),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => openScreen(context, const SettingsScreen()),
          ),
          const SizedBox(width: 4),
        ],
      ),
      drawer: Drawer(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SizedBox(height: 16),
              Text('OneLine', style: serif(34)),
              const SizedBox(height: 8),
              const Text('One sentence a day.', style: TextStyle(color: muted)),
              const SizedBox(height: 36),
              _nav(context, Icons.today_outlined, 'Today', null),
              _nav(
                context,
                Icons.calendar_month_outlined,
                'This month',
                const MonthScreen(),
              ),
              _nav(
                context,
                Icons.play_circle_outline,
                'Replay',
                const ReplayScreen(),
              ),
              _nav(
                context,
                Icons.palette_outlined,
                'Ink Shop',
                const ShopScreen(),
              ),
              _nav(
                context,
                Icons.settings_outlined,
                'Settings',
                const SettingsScreen(),
              ),
              _nav(
                context,
                Icons.shield_outlined,
                'Privacy',
                const PrivacyScreen(),
              ),
              const SizedBox(height: 32),
              Text('$year, in your own words.', style: serif(20, color: muted)),
            ],
          ),
        ),
      ),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(26, 14, 26, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Today.', style: serif(46)),
                  const SizedBox(height: 6),
                  Text(
                    DateFormat('EEEE, d MMMM', 'en').format(store.now),
                    style: const TextStyle(
                      fontSize: 14,
                      color: muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 17),
                  InkWell(
                    key: const Key('today-entry'),
                    onTap: () =>
                        openScreen(context, ComposeScreen(date: store.now)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkStroke(
                          color: today == null ? navy : moodColor(today.moodId),
                          thickness: store.activeSkin == 'skin_sharp'
                              ? 1.5
                              : 2.7,
                        ),
                        const SizedBox(height: 17),
                        Text(
                          today?.text ?? 'What stayed with you today?',
                          style: TextStyle(
                            fontSize: 21,
                            height: 1.4,
                            color: today == null ? muted : null,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (today == null) ...[
                          const SizedBox(height: 26),
                          FilledButton.icon(
                            key: const Key('write-line'),
                            onPressed: () => openScreen(
                              context,
                              ComposeScreen(date: store.now),
                            ),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text("Write today's line"),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (today?.photoPath != null) ...[
                    const SizedBox(height: 16),
                    PhotoView(path: today!.photoPath!),
                  ],
                  const SizedBox(height: 17),
                  _WeekInk(store),
                  if (today != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () =>
                            openScreen(context, ComposeScreen(date: store.now)),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Edit today'),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (!store.removeAds)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
              child: Semantics(
                button: true,
                label: 'Open Ink Shop',
                child: InkWell(
                  onTap: () => openScreen(context, const ShopScreen()),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: Theme.of(
                        context,
                      ).colorScheme.surface.withValues(alpha: .22),
                      border: Border.all(color: coral.withValues(alpha: .5)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.campaign_outlined, color: coral, size: 23),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Longer lines, extra moods, Replay+ — open Shop',
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.3,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: coral,
                          size: 28,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _nav(
    BuildContext context,
    IconData icon,
    String label,
    Widget? page,
  ) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(label),
    onTap: () {
      Navigator.pop(context);
      if (page != null) openScreen(context, page);
    },
  );
}

class _WeekInk extends StatelessWidget {
  final AppStore store;
  const _WeekInk(this.store);
  @override
  Widget build(BuildContext context) {
    final now = store.now;
    final monday = DateTime(now.year, now.month, now.day - now.weekday + 1);
    final streak = store.streak;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 15),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: .72),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text('This week', style: serif(20)),
              const Spacer(),
              Text(
                '$streak-day streak',
                style: const TextStyle(
                  color: coral,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 21),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                Builder(
                  builder: (context) {
                    final date = DateTime(
                      monday.year,
                      monday.month,
                      monday.day + i,
                    );
                    final entry = store.entryOn(date);
                    return Column(
                      children: [
                        Container(
                          width: 17,
                          height: 17,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: entry == null
                                ? Colors.transparent
                                : moodColor(entry.moodId),
                            border: Border.all(
                              color: entry == null
                                  ? coral.withValues(alpha: .2)
                                  : moodColor(entry.moodId),
                              width: 1.3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i],
                          style: const TextStyle(color: muted, fontSize: 11),
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
