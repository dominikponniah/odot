// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Odot';

  @override
  String get navToday => 'Hoy';

  @override
  String get navInbox => 'Bandeja';

  @override
  String get navUpcoming => 'Próximas';

  @override
  String get navProjects => 'Proyectos';

  @override
  String get newTask => 'Nueva tarea';

  @override
  String get settings => 'Ajustes';

  @override
  String get undo => 'Deshacer';

  @override
  String get complete => 'Completar';

  @override
  String get scheduledTomorrow => 'Mañana';

  @override
  String get syncOffline => 'Sin conexión';

  @override
  String get syncSynced => 'Sincronizado';

  @override
  String syncPending(int count) {
    return '$count pendientes';
  }

  @override
  String syncRejected(int count) {
    return '$count rechazados';
  }

  @override
  String get reminderBatteryWarning =>
      'Los recordatorios pueden llegar tarde: la optimización de batería está activa';

  @override
  String get backupNow => 'Copiar ahora';

  @override
  String get restoreBackup => 'Restaurar copia';
}
