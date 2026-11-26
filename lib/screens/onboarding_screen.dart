import 'package:flutter/material.dart';
import '../app_scope.dart';
import '../widgets/ink_ui.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _page = 0;
  bool _saving = false;
  static const _titles = [
    'One sentence.\nOne day.',
    'A color for\nhow it felt.',
    'Your year,\nin your words.',
  ];
  static const _bodies = [
    'Write one line a day. Keep the little things that would otherwise slip away.',
    'Pick a mood color. Attach one picture if you want. The month becomes strokes.',
    'Play every line back. Lock the app with PIN or biometrics. Offline. Yours.',
  ];
  Future<void> _finish() async {
    setState(() => _saving = true);
    try {
      await AppScope.of(context).store.completeOnboarding();
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        toast(context, 'Could not save. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => InkPage(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(30, 24, 30, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('OneLine', style: serif(25)),
              const Spacer(),
              TextButton(
                onPressed: _saving ? null : _finish,
                child: const Text('Skip'),
              ),
            ],
          ),
          const Spacer(flex: 2),
          Text(_titles[_page], style: serif(48)),
          const SizedBox(height: 32),
          InkStroke(color: moods.values.elementAt(_page)),
          const SizedBox(height: 28),
          Text(
            _bodies[_page],
            style: const TextStyle(fontSize: 18, height: 1.5, color: muted),
          ),
          const Spacer(flex: 3),
          Row(
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                  width: i == _page ? 22 : 6,
                  height: 6,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: i == _page ? navy : navy.withValues(alpha: .2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              const Spacer(),
              FilledButton(
                onPressed: _saving
                    ? null
                    : () {
                        if (_page == 2) {
                          _finish();
                        } else {
                          setState(() => _page++);
                        }
                      },
                child: Text(_page == 2 ? 'Begin' : 'Next'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
