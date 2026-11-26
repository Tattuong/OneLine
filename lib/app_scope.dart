import 'package:flutter/widgets.dart';

import 'core/services/app_store.dart';
import 'core/services/billing_service.dart';
import 'core/services/reminder_service.dart';

class AppScope extends InheritedNotifier<Listenable> {
  final AppStore store;
  final BillingService billing;
  final ReminderService reminders;
  AppScope({
    super.key,
    required this.store,
    required this.billing,
    required this.reminders,
    required super.child,
  }) : super(notifier: Listenable.merge([store, billing]));

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;
}
