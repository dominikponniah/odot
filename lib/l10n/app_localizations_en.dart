// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Odot';

  @override
  String get navToday => 'Today';

  @override
  String get navInbox => 'Inbox';

  @override
  String get navUpcoming => 'Upcoming';

  @override
  String get navProjects => 'Projects';

  @override
  String get newTask => 'New task';

  @override
  String get settings => 'Settings';

  @override
  String get undo => 'Undo';

  @override
  String get complete => 'Complete';

  @override
  String get scheduledTomorrow => 'Tomorrow';

  @override
  String get syncOffline => 'Offline';

  @override
  String get syncSynced => 'Synced';

  @override
  String syncPending(int count) {
    return '$count waiting';
  }

  @override
  String syncRejected(int count) {
    return '$count rejected';
  }

  @override
  String get reminderBatteryWarning =>
      'Reminders may be late: battery optimisation is on';

  @override
  String get backupNow => 'Back up now';

  @override
  String get restoreBackup => 'Restore from backup';
}
