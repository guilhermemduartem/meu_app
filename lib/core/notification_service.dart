import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';

import '../models/notificacao.dart';
import '../router/app_router.dart';

/// Notificação LOCAL (não é push remoto de verdade — FCM/APNs exigem
/// credenciais/projeto configurados fora deste ambiente). Disparada quando
/// o [NotificationPoller] detecta uma notificação nova via polling; ao
/// tocar, navega direto pro destino usando [rootNavigatorKey].
class NotificationService {
  NotificationService._();

  static final instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(android: androidSettings, iOS: iosSettings);
    await _plugin.initialize(settings: settings, onDidReceiveNotificationResponse: _onTap);
    _initialized = true;
  }

  void _onTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || !payload.contains('|')) return;
    final partes = payload.split('|');
    final tipo = partes[0];
    final referenciaId = partes[1];
    if (referenciaId.isEmpty) return;

    final context = rootNavigatorKey.currentState?.overlay?.context;
    if (context == null) return;
    if (tipo == 'recomendacao') {
      GoRouter.of(context).push('/recommendation/$referenciaId');
    }
  }

  Future<void> show(Notificacao n) async {
    await init();
    const androidDetails = AndroidNotificationDetails(
      'recomenda_notificacoes',
      'Notificações',
      channelDescription: 'Novas recomendações, comentários, curtidas e convites',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails, iOS: DarwinNotificationDetails());
    final payload = '${n.tipo.name}|${n.referenciaId ?? ''}';
    await _plugin.show(
      id: n.id,
      title: 'Recomenda',
      body: n.texto,
      notificationDetails: details,
      payload: payload,
    );
  }
}
