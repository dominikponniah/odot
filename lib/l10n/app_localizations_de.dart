// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Odot';

  @override
  String get navToday => 'Heute';

  @override
  String get navInbox => 'Eingang';

  @override
  String get navUpcoming => 'Demnächst';

  @override
  String get navProjects => 'Projekte';

  @override
  String get newTask => 'Neue Aufgabe';

  @override
  String get settings => 'Einstellungen';

  @override
  String get undo => 'Rückgängig';

  @override
  String get complete => 'Erledigt';

  @override
  String get scheduledTomorrow => 'Morgen';

  @override
  String get syncOffline => 'Offline';

  @override
  String get syncSynced => 'Synchronisiert';

  @override
  String syncPending(int count) {
    return '$count wartend';
  }

  @override
  String syncRejected(int count) {
    return '$count abgelehnt';
  }

  @override
  String get reminderBatteryWarning =>
      'Erinnerungen können zu spät sein: Akku-Optimierung ist aktiv';

  @override
  String get backupNow => 'Jetzt sichern';

  @override
  String get restoreBackup => 'Aus Sicherung wiederherstellen';
}
