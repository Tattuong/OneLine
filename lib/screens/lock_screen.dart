import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import '../app_scope.dart';
import '../widgets/ink_ui.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _pin = TextEditingController();
  String? _error;
  bool _checking = false;
  int _attempts = 0;
  int _wait = 0;
  Timer? _timer;
  void _verify() {
    if (_wait > 0) return;
    if (AppScope.of(context).store.verifyPin(_pin.text)) return;
    _pin.clear();
    _attempts++;
    setState(() => _error = 'Wrong PIN.');
    if (_attempts >= 5) {
      setState(() {
        _wait = 30;
        _error = 'Please wait before trying again.';
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() => _wait--);
        if (_wait <= 0) {
          _attempts = 0;
          timer.cancel();
        }
      });
    }
  }

  Future<void> _biometric() async {
    if (_checking) return;
    final store = AppScope.of(context).store;
    setState(() => _checking = true);
    try {
      final allowed = await LocalAuthentication().authenticate(
        localizedReason: 'Unlock OneLine',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (allowed && mounted) store.unlockBiometric();
    } catch (_) {
      if (mounted) setState(() => _error = 'Use your PIN to unlock.');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    return InkPage(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(40),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 330),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('OneLine', style: serif(40)),
                const SizedBox(height: 28),
                const InkStroke(),
                const SizedBox(height: 36),
                Text(
                  'A little space, just for you.',
                  style: serif(22),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                TextField(
                  key: const Key('unlock-pin'),
                  controller: _pin,
                  obscureText: true,
                  maxLength: 4,
                  enabled: _wait == 0,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onSubmitted: (_) => _verify(),
                  decoration: InputDecoration(
                    labelText: 'Enter PIN',
                    counterText: '',
                    errorText: _error,
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: _wait > 0 ? null : _verify,
                  child: Text(_wait > 0 ? 'Try again in $_wait s' : 'Unlock'),
                ),
                if (store.biometricOn)
                  TextButton.icon(
                    onPressed: _checking ? null : _biometric,
                    icon: const Icon(Icons.fingerprint),
                    label: const Text('Use biometrics'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
