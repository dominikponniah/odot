// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Odot';

  @override
  String get navToday => 'Hoje';

  @override
  String get navInbox => 'Caixa';

  @override
  String get navUpcoming => 'Em breve';

  @override
  String get navProjects => 'Projetos';

  @override
  String get newTask => 'Nova tarefa';

  @override
  String get settings => 'Definições';

  @override
  String get undo => 'Anular';

  @override
  String get complete => 'Concluir';

  @override
  String get scheduledTomorrow => 'Amanhã';

  @override
  String get syncOffline => 'Offline';

  @override
  String get syncSynced => 'Sincronizado';

  @override
  String syncPending(int count) {
    return '$count à espera';
  }

  @override
  String syncRejected(int count) {
    return '$count rejeitados';
  }

  @override
  String get reminderBatteryWarning =>
      'Os lembretes podem atrasar: a otimização da bateria está ativa';

  @override
  String get backupNow => 'Copiar agora';

  @override
  String get restoreBackup => 'Restaurar cópia';
}
