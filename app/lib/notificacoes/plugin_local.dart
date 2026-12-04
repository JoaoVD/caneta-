import 'package:flutter/services.dart';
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
      'lembretes_caneta',
      'Lembretes do Caneta+',
      channelDescription: 'Aplicações, consultas, água e refeições',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> _iniciar() => _iniciado ??= _plugin
      .initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_lembrete'),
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
    Future<void> agendarCom(AndroidScheduleMode modo) => _plugin.zonedSchedule(
      id: id,
      title: titulo,
      body: corpo,
      scheduledDate: quando,
      notificationDetails: _detalhes,
      androidScheduleMode: modo,
      matchDateTimeComponents: repetirDiariamente
          ? DateTimeComponents.time
          : null,
    );

    if (await _android?.canScheduleExactNotifications() == true) {
      try {
        await agendarCom(AndroidScheduleMode.exactAllowWhileIdle);
        return;
      } on PlatformException catch (e) {
        if (e.code != 'exact_alarms_not_permitted') rethrow;
      }
    }
    await agendarCom(AndroidScheduleMode.inexactAllowWhileIdle);
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> mostrarTeste() async {
    await _iniciar();
    await _plugin.show(
      id: 3,
      title: 'Notificação de teste',
      body: 'Os lembretes do Caneta+ podem aparecer neste aparelho.',
      notificationDetails: _detalhes,
    );
  }

  @override
  Future<bool?> pedirHorarioExato() async {
    await _iniciar();
    final android = _android;
    if (android == null) return null;
    if (await android.canScheduleExactNotifications() == true) return true;
    return await android.requestExactAlarmsPermission() ?? false;
  }

  @override
  Future<bool> pedirPermissao() async {
    await _iniciar();
    final android = _android;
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
