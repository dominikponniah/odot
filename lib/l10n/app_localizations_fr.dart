// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Odot';

  @override
  String get navToday => 'Aujourd’hui';

  @override
  String get navInbox => 'Boîte';

  @override
  String get navUpcoming => 'À venir';

  @override
  String get navProjects => 'Projets';

  @override
  String get newTask => 'Nouvelle tâche';

  @override
  String get settings => 'Réglages';

  @override
  String get undo => 'Annuler';

  @override
  String get complete => 'Terminer';

  @override
  String get scheduledTomorrow => 'Demain';

  @override
  String get syncOffline => 'Hors ligne';

  @override
  String get syncSynced => 'Synchronisé';

  @override
  String syncPending(int count) {
    return '$count en attente';
  }

  @override
  String syncRejected(int count) {
    return '$count refusés';
  }

  @override
  String get reminderBatteryWarning =>
      'Les rappels peuvent être en retard : l’optimisation de la batterie est active';

  @override
  String get backupNow => 'Sauvegarder';

  @override
  String get restoreBackup => 'Restaurer';
}
