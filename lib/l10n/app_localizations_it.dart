// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'Odot';

  @override
  String get navToday => 'Oggi';

  @override
  String get navInbox => 'Casella';

  @override
  String get navUpcoming => 'In arrivo';

  @override
  String get navProjects => 'Progetti';

  @override
  String get newTask => 'Nuova attività';

  @override
  String get settings => 'Impostazioni';

  @override
  String get undo => 'Annulla';

  @override
  String get complete => 'Completa';

  @override
  String get scheduledTomorrow => 'Domani';

  @override
  String get syncOffline => 'Offline';

  @override
  String get syncSynced => 'Sincronizzato';

  @override
  String syncPending(int count) {
    return '$count in attesa';
  }

  @override
  String syncRejected(int count) {
    return '$count rifiutati';
  }

  @override
  String get reminderBatteryWarning =>
      'I promemoria possono essere in ritardo: l’ottimizzazione della batteria è attiva';

  @override
  String get backupNow => 'Esegui backup';

  @override
  String get restoreBackup => 'Ripristina backup';
}
