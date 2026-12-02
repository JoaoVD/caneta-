import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdados;
import 'package:timezone/timezone.dart' as tz;

import 'lembretes.dart';

/// [PluginNotificacoes] com `flutter_local_notifications`.
class PluginNotificacoesLocal implements PluginNotificacoes {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _iniciado;

  static const _detalhes = NotificationDetails(
    android: AndroidNotificationDetails(
      'lembretes',
      'Lembretes',
      channelDescription: 'Aplicações, consultas, água e refeições',
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> _iniciar() => _iniciado ??= _plugin
      .initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // A permissão é pedida no onboarding ou ao ativar lembretes.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      )
      .then((_) {});

  @override
  Future<void> cancelarTodos() async {
    await _iniciar();
    await _plugin.cancelAll();
  }

  @override
  Future<void> agendar(
    int id,
    String titulo,
    String? corpo,
    tz.TZDateTime quando, {
    bool repetirDiariamente = false,
  }) async {
    await _iniciar();
    await _plugin.zonedSchedule(
      id: id,
      title: titulo,
      body: corpo,
      scheduledDate: quando,
      notificationDetails: _detalhes,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: repetirDiariamente
          ? DateTimeComponents.time
          : null,
    );
  }

  @override
  Future<bool> pedirPermissao() async {
    await _iniciar();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        ) ??
        false;
  }
}

/// Fuso do aparelho (`flutter_timezone`); se não for reconhecido, UTC.
Future<tz.Location> fusoDoAparelho() async {
  tzdados.initializeTimeZones();
  try {
    final info = await FlutterTimezone.getLocalTimezone();
    return tz.getLocation(info.identifier);
  } catch (_) {
    return tz.UTC;
  }
}
