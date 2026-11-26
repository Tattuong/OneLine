import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_scope.dart';
import '../widgets/ink_ui.dart';
import 'compose_screen.dart';
import 'home_screen.dart';

class MonthScreen extends StatefulWidget {
  final DateTime? initialMonth;
  const MonthScreen({super.key, this.initialMonth});
  @override
  State<MonthScreen> createState() => _MonthScreenState();
}

class _MonthScreenState extends State<MonthScreen> {
  DateTime? _month;
  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    _month ??= widget.initialMonth ?? DateTime(store.now.year, store.now.month);
    final month = _month!;
    final count = DateTime(month.year, month.month + 1, 0).day;
    return InkPage(
      waves: false,
      appBar: AppBar(
        title: Text('OneLine', style: serif(24)),
        actions: [
          IconButton(
            tooltip: 'Choose month',
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () async {
              final chosen = await showDatePicker(
                context: context,
                initialDate: month,
                firstDate: DateTime(1970),
                lastDate: DateTime(store.now.year + 1),
              );
              if (chosen != null && mounted) {
                setState(() => _month = DateTime(chosen.year, chosen.month));
              }
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 7, 18, 9),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => setState(
                    () => _month = DateTime(month.year, month.month - 1),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        DateFormat('MMMM', 'en').format(month),
                        style: serif(32),
                      ),
                      if (month.year != store.now.year)
                        Text(
                          month.year.toString(),
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => setState(
                    () => _month = DateTime(month.year, month.month + 1),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(22, 0, 16, 24),
              itemCount: count,
              itemBuilder: (context, i) {
                final day = DateTime(month.year, month.month, i + 1);
                final entry = store.entryOn(day);
                final isFuture = day.isAfter(
                  DateTime(store.now.year, store.now.month, store.now.day),
                );
                final label = (i + 1).toString().padLeft(2, '0');
                return Semantics(
                  label:
                      DateFormat('d MMMM', 'en').format(day) +
                      (entry == null ? ', no line' : ', ${entry.text}'),
                  child: InkWell(
                    onTap: isFuture
                        ? null
                        : () => openScreen(context, ComposeScreen(date: day)),
                    child: SizedBox(
                      height: 37,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 31,
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: isFuture
                                    ? muted.withValues(alpha: .4)
                                    : muted,
                              ),
                            ),
                          ),
                          Expanded(
                            child: entry == null
                                ? Divider(
                                    color: muted.withValues(alpha: .13),
                                    thickness: 1,
                                    endIndent: 2,
                                  )
                                : InkStroke(
                                    color: moodColor(entry.moodId),
                                    height: 22,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
