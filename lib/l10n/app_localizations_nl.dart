// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class AppLocalizationsNl extends AppLocalizations {
  AppLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get appTitle => 'Odot';

  @override
  String get navToday => 'Vandaag';

  @override
  String get navInbox => 'Inbox';

  @override
  String get navUpcoming => 'Binnenkort';

  @override
  String get navProjects => 'Projecten';

  @override
  String get newTask => 'Nieuwe taak';

  @override
  String get settings => 'Instellingen';

  @override
  String get undo => 'Ongedaan maken';

  @override
  String get complete => 'Voltooien';

  @override
  String get scheduledTomorrow => 'Morgen';

  @override
  String get syncOffline => 'Offline';

  @override
  String get syncSynced => 'Gesynchroniseerd';

  @override
  String syncPending(int count) {
    return '$count wachtend';
  }

  @override
  String syncRejected(int count) {
    return '$count geweigerd';
  }

  @override
  String get reminderBatteryWarning =>
      'Herinneringen kunnen te laat zijn: batterij-optimalisatie staat aan';

  @override
  String get backupNow => 'Nu back-uppen';

  @override
  String get restoreBackup => 'Back-up herstellen';
}
