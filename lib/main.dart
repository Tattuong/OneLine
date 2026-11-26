import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'app_scope.dart';
import 'core/services/app_store.dart';
import 'core/services/billing_service.dart';
import 'core/services/reminder_service.dart';
import 'core/services/storage_service.dart';
import 'screens/home_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/onboarding_screen.dart';
import 'widgets/ink_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await StorageService.instance.init();
    final store = await AppStore.load();
    runApp(OneLineApp(store: store, enablePlatformServices: true));
  } catch (_) {
    // Never replace an unreadable old journal with an empty list.
    runApp(const MaterialApp(home: RecoveryErrorScreen()));
  }
}

class OneLineApp extends StatefulWidget {
  final AppStore store;
  final bool enablePlatformServices;
  final Widget? home;
  const OneLineApp({
    super.key,
    required this.store,
    this.enablePlatformServices = false,
    this.home,
  });
  @override
  State<OneLineApp> createState() => _OneLineAppState();
}

class _OneLineAppState extends State<OneLineApp> with WidgetsBindingObserver {
  late final BillingService _billing;
  final ReminderService _reminders = ReminderService();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _billing = BillingService(widget.store);
    if (widget.enablePlatformServices) {
      unawaited(_billing.init());
      if (widget.store.remindersOn) {
        unawaited(
          _reminders
              .setEnabled(true, writtenToday: widget.store.today != null)
              .catchError((Object _) => false),
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) widget.store.lock();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _billing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    store: widget.store,
    billing: _billing,
    reminders: _reminders,
    child: AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final dark = widget.store.darkMode;
        final locked = widget.store.lockOn && !widget.store.unlocked;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'OneLine',
          theme: appTheme(widget.store),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en')],
          home:
              widget.home ??
              (widget.store.onboarded
                  ? const HomeScreen()
                  : const OnboardingScreen()),
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: Stack(
              children: [
                if (child != null)
                  ExcludeSemantics(
                    excluding: locked,
                    child: ExcludeFocus(
                      excluding: locked,
                      child: IgnorePointer(ignoring: locked, child: child),
                    ),
                  ),
                if (locked)
                  Positioned.fill(
                    child: HeroControllerScope.none(
                      child: Navigator(
                        onGenerateRoute: (_) => MaterialPageRoute<void>(
                          builder: (_) => const LockScreen(),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class RecoveryErrorScreen extends StatelessWidget {
  const RecoveryErrorScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('OneLine', style: serif(34)),
              const SizedBox(height: 24),
              const Text(
                'Your journal could not be opened.',
                style: TextStyle(fontSize: 20),
              ),
              const SizedBox(height: 14),
              const Text(
                'Your saved data has been kept. Reopen the app to try again. '
                'Please keep the app installed while recovering your journal.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
