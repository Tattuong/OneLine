import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_scope.dart';
import '../models/line_entry.dart';
import '../widgets/ink_ui.dart';
import 'home_screen.dart';
import 'shop_screen.dart';

class ReplayScreen extends StatefulWidget {
  const ReplayScreen({super.key});
  @override
  State<ReplayScreen> createState() => _ReplayScreenState();
}

class _ReplayScreenState extends State<ReplayScreen> {
  int? _year;
  int _index = 0;
  double _speed = 1;
  bool _playing = false;
  Timer? _timer;
  List<LineEntry> _lines = [];
  void _pause() {
    _timer?.cancel();
    setState(() => _playing = false);
  }

  void _play() {
    if (_lines.isEmpty) return;
    if (_index == _lines.length - 1) _index = 0;
    setState(() => _playing = true);
    _timer?.cancel();
    _timer = Timer.periodic(Duration(milliseconds: (2500 / _speed).round()), (
      timer,
    ) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_index + 1 < _lines.length) {
        setState(() => _index++);
      } else {
        _pause();
        try {
          final amount = await AppScope.of(context).store.rewardReplay();
          if (mounted && amount > 0) {
            toast(context, 'A year, in your words. +$amount stars');
          }
        } catch (_) {
          /* Playback remains available if a reward cannot be saved. */
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    _year ??= store.now.year;
    _lines = store.entries.reversed
        .where((entry) => entry.date.year == _year)
        .toList();
    if (_index >= _lines.length) _index = 0;
    final line = _lines.isEmpty ? null : _lines[_index];
    return InkPage(
      appBar: AppBar(title: Text('OneLine', style: serif(24))),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 22, 26, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Replay the year.', style: serif(36)),
            const SizedBox(height: 16),
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous year',
                  onPressed: () {
                    _pause();
                    setState(() {
                      _year = _year! - 1;
                      _index = 0;
                    });
                  },
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  _year.toString(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                IconButton(
                  tooltip: 'Next year',
                  onPressed: _year! >= store.now.year
                      ? null
                      : () {
                          _pause();
                          setState(() {
                            _year = _year! + 1;
                            _index = 0;
                          });
                        },
                  icon: const Icon(Icons.chevron_right),
                ),
                const Spacer(),
                if (store.feature('feat_replay_plus'))
                  DropdownButton<double>(
                    value: _speed,
                    underline: const SizedBox.shrink(),
                    items: [.5, 1.0, 2.0]
                        .map(
                          (speed) => DropdownMenuItem(
                            value: speed,
                            child: Text('$speed×'),
                          ),
                        )
                        .toList(),
                    onChanged: (speed) {
                      _pause();
                      setState(() => _speed = speed!);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 24),
            InkStroke(
              color: line == null ? navy : moodColor(line.moodId),
              progress: _lines.length <= 1 ? .95 : _index / (_lines.length - 1),
            ),
            const SizedBox(height: 30),
            Expanded(
              child: SingleChildScrollView(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  child: Column(
                    key: ValueKey(line?.dateKey),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (line != null)
                        Text(
                          DateFormat('d MMMM', 'en').format(line.date),
                          style: const TextStyle(color: muted, fontSize: 14),
                        ),
                      const SizedBox(height: 16),
                      Text(
                        line?.text ?? 'No sentences this year yet.',
                        style: serif(29),
                      ),
                      if (line?.photoPath != null) ...[
                        const SizedBox(height: 24),
                        PhotoView(path: line!.photoPath!),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (_lines.isNotEmpty) ...[
              Slider(
                value: _index.toDouble(),
                min: 0,
                max: (_lines.length - 1).clamp(1, 100000).toDouble(),
                onChanged: (value) {
                  _pause();
                  setState(
                    () => _index = value.round().clamp(0, _lines.length - 1),
                  );
                },
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Previous line',
                    onPressed: _index == 0
                        ? null
                        : () {
                            _pause();
                            setState(() => _index--);
                          },
                    icon: const Icon(Icons.skip_previous_rounded),
                  ),
                  const SizedBox(width: 18),
                  FilledButton.icon(
                    onPressed: _playing ? _pause : _play,
                    icon: Icon(
                      _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    ),
                    label: Text(_playing ? 'Pause' : 'Play'),
                  ),
                  const SizedBox(width: 18),
                  IconButton(
                    tooltip: 'Next line',
                    onPressed: _index + 1 >= _lines.length
                        ? null
                        : () {
                            _pause();
                            setState(() => _index++);
                          },
                    icon: const Icon(Icons.skip_next_rounded),
                  ),
                ],
              ),
            ],
            if (!store.feature('feat_replay_plus'))
              Center(
                child: TextButton(
                  onPressed: () => openScreen(context, const ShopScreen()),
                  child: const Text('A little more control with Replay+'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
