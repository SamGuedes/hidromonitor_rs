import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme/app_theme.dart';
import '../models/estacao.dart';

class NotificacaoService {
  static const String _canalId = 'hidromonitor_alertas_v1';
  static const String _canalNome = 'Alertas Hidrometeorológicos';
  static const String _canalDesc =
      'Notificações indicativas de atenção, alerta e emergência das estações monitoradas.';

  static final FlutterLocalNotificationsPlugin plugin =
      FlutterLocalNotificationsPlugin();

  static bool _inicializado = false;
  static final Set<String> _alertasJaDisparados = {};

  static Future<void> inicializar() async {
    if (kIsWeb || _inicializado) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(android: android, iOS: ios);
    await plugin.initialize(settings);
    _inicializado = true;
  }

  /// Solicita autorização do usuário para notificações locais (Android 13+ / iOS).
  static Future<bool> solicitarPermissao() async {
    if (kIsWeb) return true;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final status = await Permission.notification.request();
        return status.isGranted;
      }
      final iosPlugin = plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      final ok = await iosPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return ok ?? true;
    } catch (_) {
      return false;
    }
  }

  /// Dispara alerta local para uma estação específica.
  static Future<void> mostrarAlerta({
    required Estacao estacao,
    bool forcar = false,
  }) async {
    if (kIsWeb) return;
    final nivel = estacao.nivelGeral;
    if (!forcar &&
        (nivel == NivelAlerta.normal ||
            nivel == NivelAlerta.semDados ||
            nivel == NivelAlerta.manutencao)) {
      return;
    }

    final chave = '${estacao.codigo}:${nivel.name}';
    if (!forcar && _alertasJaDisparados.contains(chave)) return;
    _alertasJaDisparados.add(chave);

    final androidDetails = AndroidNotificationDetails(
      _canalId,
      _canalNome,
      channelDescription: _canalDesc,
      importance: Importance.high,
      priority: Priority.high,
      color: nivel.cor,
      styleInformation: BigTextStyleInformation(
        '${estacao.descricaoRiscoAlagamento()} '
        '${estacao.nivelRio != null ? 'Rio: ${estacao.nivelRio!.toStringAsFixed(2)} m. ' : ''}'
        '${estacao.chuva24h != null ? 'Chuva 24h: ${estacao.chuva24h!.toStringAsFixed(1)} mm. ' : ''}'
        'Alerta indicativo — acompanhe comunicados oficiais da Defesa Civil.',
      ),
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    final details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    await plugin.show(
      estacao.codigo.hashCode,
      '${nivel.label.toUpperCase()} — ${estacao.nome}',
      estacao.descricaoRiscoAlagamento(),
      details,
    );
  }

  /// Verifica estações favoritas e dispara alertas locais caso alguma esteja em atenção/alerta/emergência.
  static Future<void> verificarFavoritos(
    List<Estacao> estacoes,
    Set<String> codigosFavoritos,
  ) async {
    for (final e in estacoes) {
      if (codigosFavoritos.contains(e.codigo)) {
        await mostrarAlerta(estacao: e);
      }
    }
  }

  /// Dispara notificação de teste (Critério de Aceite HM-07).
  static Future<bool> mostrarNotificacaoTeste({Estacao? estacao}) async {
    if (kIsWeb) return true;
    await inicializar();
    final permissao = await solicitarPermissao();

    const androidDetails = AndroidNotificationDetails(
      _canalId,
      _canalNome,
      channelDescription: _canalDesc,
      importance: Importance.max,
      priority: Priority.high,
      color: AppTheme.laranja,
      styleInformation: BigTextStyleInformation(
        'Notificação de teste do HidroMonitor RS recebida com sucesso. '
        'Alertas locais das estações favoritas estão configurados. '
        'Lembrete: alertas são indicativos e não substituem comunicados oficiais da Defesa Civil.',
      ),
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    final titulo = estacao != null
        ? 'Teste de Alerta — ${estacao.nome}'
        : 'Teste de Alerta — HidroMonitor RS';
    final corpo = estacao != null
        ? 'Simulação para ${estacao.codigo} (${estacao.nivelGeral.label}). Alerta não oficial.'
        : 'Notificação local de teste disparada com sucesso.';

    try {
      await plugin.show(999001, titulo, corpo, details);
      return permissao;
    } catch (_) {
      return false;
    }
  }
}
