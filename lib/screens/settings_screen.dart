import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import '../app_scope.dart';
import '../widgets/ink_ui.dart';
import 'home_screen.dart';
import 'shop_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final store = scope.store;
    Future<void> save(Future<void> Function() action) async {
      try {
        await action();
      } catch (_) {
        if (context.mounted) {
          toast(context, 'Could not save your preference. Please try again.');
        }
      }
    }

    return InkPage(
      appBar: AppBar(title: Text('Settings', style: serif(26))),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 30),
        children: [
          Text('Make room for you.', style: serif(30)),
          const SizedBox(height: 24),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Dark paper'),
            subtitle: const Text('A softer page after sunset.'),
            value: store.darkMode,
            onChanged: (value) => save(() => store.setDarkMode(value)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Evening reminder'),
            subtitle: const Text('A gentle nudge at 8:00 PM.'),
            value: store.remindersOn,
            onChanged: !scope.reminders.supported
                ? null
                : (value) async {
                    try {
                      final enabled = await scope.reminders.setEnabled(
                        value,
                        writtenToday: store.today != null,
                      );
                      if (enabled) {
                        await store.setReminders(value);
                      } else if (context.mounted) {
                        toast(
                          context,
                          'Allow notifications in device settings to enable reminders.',
                        );
                      }
                    } catch (_) {
                      if (context.mounted) {
                        toast(
                          context,
                          'Could not update the reminder. Please try again.',
                        );
                      }
                    }
                  },
          ),
          const Divider(height: 32),
          Text('Keep it yours.', style: serif(23)),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('App lock'),
            subtitle: const Text('Protect your journal with a 4-digit PIN.'),
            value: store.lockOn,
            onChanged: (value) async {
              if (value) {
                final pin = await showDialog<String>(
                  context: context,
                  builder: (_) => const _PinSetup(),
                );
                if (pin != null) await save(() => store.setPin(pin));
              } else {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Turn off app lock?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Keep lock'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Turn off'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) await save(store.disableLock);
              }
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Biometrics'),
            subtitle: const Text('Use the biometrics set up on your device.'),
            value: store.biometricOn,
            onChanged: !store.lockOn
                ? null
                : (value) async {
                    try {
                      if (value) {
                        final auth = LocalAuthentication();
                        if (!await auth.canCheckBiometrics ||
                            (await auth.getAvailableBiometrics()).isEmpty) {
                          if (context.mounted) {
                            toast(
                              context,
                              'Set up biometrics in device settings first.',
                            );
                          }
                          return;
                        }
                        if (!await auth.authenticate(
                          localizedReason:
                              'Enable biometric unlock for OneLine',
                          options: const AuthenticationOptions(
                            biometricOnly: true,
                            stickyAuth: true,
                          ),
                        )) {
                          return;
                        }
                      }
                      await store.setBiometric(value);
                    } catch (_) {
                      if (context.mounted) {
                        toast(
                          context,
                          'Biometrics are not available on this device.',
                        );
                      }
                    }
                  },
          ),
          const Divider(height: 32),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.ios_share_outlined),
            title: const Text('Export this year'),
            subtitle: const Text('Copy your sentences as text.'),
            trailing: !store.feature('feat_export')
                ? const Icon(Icons.lock_outline, size: 18)
                : null,
            onTap: () async {
              if (!store.feature('feat_export')) {
                openScreen(context, const ShopScreen());
                return;
              }
              final text = store.exportYear(store.now.year);
              if (text.isEmpty) {
                toast(context, 'No sentences this year yet.');
                return;
              }
              await Clipboard.setData(ClipboardData(text: text));
              if (context.mounted) toast(context, 'Your year is copied.');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.palette_outlined),
            title: const Text('Ink Shop'),
            onTap: () => openScreen(context, const ShopScreen()),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.shield_outlined),
            title: const Text('Privacy'),
            onTap: () => openScreen(context, const PrivacyScreen()),
          ),
          if (store.lockOn)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_outline),
              title: const Text('Lock now'),
              onTap: store.lock,
            ),
          const SizedBox(height: 32),
          Center(
            child: Text('OneLine', style: serif(24, color: muted)),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'One sentence a day. Offline. Yours.',
              style: TextStyle(color: muted, fontSize: 13),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text('1.0.1', style: TextStyle(color: muted, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _PinSetup extends StatefulWidget {
  const _PinSetup();
  @override
  State<_PinSetup> createState() => _PinSetupState();
}

class _PinSetupState extends State<_PinSetup> {
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  @override
  void dispose() {
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Set a 4-digit PIN'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _pin,
          autofocus: true,
          obscureText: true,
          maxLength: 4,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: 'PIN', counterText: ''),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _confirm,
          obscureText: true,
          maxLength: 4,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: 'Confirm PIN',
            counterText: '',
            errorText: _error,
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (_pin.text.length != 4) {
            setState(() => _error = 'Use a 4-digit PIN.');
            return;
          }
          if (_pin.text != _confirm.text) {
            setState(() => _error = 'PINs do not match.');
            return;
          }
          Navigator.pop(context, _pin.text);
        },
        child: const Text('Save PIN'),
      ),
    ],
  );
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});
  @override
  Widget build(BuildContext context) => InkPage(
    waves: false,
    appBar: AppBar(title: Text('Privacy', style: serif(26))),
    child: ListView(
      padding: const EdgeInsets.all(26),
      children: [
        Text('Your words stay yours.', style: serif(32)),
        const SizedBox(height: 24),
        const Text(
          'OneLine stores your sentences, one optional photo per day, mood colors, '
          'PIN hash, stars, and shop unlocks on this device. There is no OneLine account.',
          style: TextStyle(fontSize: 16, height: 1.6),
        ),
        const SizedBox(height: 22),
        Text('Photos & reminders', style: serif(22)),
        const SizedBox(height: 12),
        const Text(
          'You choose each photo using the device photo picker. An optional evening '
          'reminder uses a local notification. Biometric checks are handled by your device.',
          style: TextStyle(fontSize: 16, height: 1.6),
        ),
        const SizedBox(height: 22),
        Text('Purchases', style: serif(22)),
        const SizedBox(height: 12),
        const Text(
          'Google Play or the App Store handles purchases. OneLine reads a remote '
          'shop availability setting from api2.blwsmartware.net/R244.json. '
          'Your journal and photos are not sent to that service.',
          style: TextStyle(fontSize: 16, height: 1.6),
        ),
        const SizedBox(height: 22),
        Text('Keep a copy', style: serif(22)),
        const SizedBox(height: 12),
        const Text(
          'Deleting the app or clearing its storage may remove your journal. '
          'Device backups depend on your operating system settings. '
          'Export lets you copy your sentences as text.',
          style: TextStyle(fontSize: 16, height: 1.6),
        ),
      ],
    ),
  );
}
