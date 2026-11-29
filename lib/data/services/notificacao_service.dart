import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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
  /// No Android dispara notificação nativa; na Web exibe banner superior estilo Android.
  static Future<bool> mostrarNotificacaoTeste({
    BuildContext? context,
    Estacao? estacao,
  }) async {
    final titulo = estacao != null
        ? 'Alerta Indicativo — ${estacao.nome}'
        : 'Alerta Indicativo — HidroMonitor RS';
    final corpo = estacao != null
        ? '${estacao.codigo} (${estacao.nivelGeral.label}): ${estacao.descricaoRiscoAlagamento()} Não substitui comunicados oficiais da Defesa Civil.'
        : 'Notificação de teste recebida com sucesso. Alertas locais das estações favoritas ativos. Não substitui comunicados oficiais da Defesa Civil.';
    final cor = estacao?.nivelGeral.cor ?? AppTheme.laranja;

    if (kIsWeb) {
      if (context != null && context.mounted) {
        _mostrarBannerSuperior(
          context: context,
          titulo: titulo,
          corpo: corpo,
          cor: cor,
        );
      }
      return true;
    }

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

    try {
      await plugin.show(999001, titulo, corpo, details);
      return permissao;
    } catch (_) {
      return false;
    }
  }

  static OverlayEntry? _bannerAtual;

  /// Exibe uma notificação estilo "heads-up" do Android no topo da tela (usada na demo Web).
  static void _mostrarBannerSuperior({
    required BuildContext context,
    required String titulo,
    required String corpo,
    required Color cor,
  }) {
    _bannerAtual?.remove();
    _bannerAtual = null;

    final overlay = Overlay.of(context, rootOverlay: true);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _BannerNotificacaoTopo(
        titulo: titulo,
        corpo: corpo,
        cor: cor,
        onFechar: () {
          if (_bannerAtual == entry) {
            entry.remove();
            _bannerAtual = null;
          }
        },
      ),
    );

    _bannerAtual = entry;
    overlay.insert(entry);
  }
}

class _BannerNotificacaoTopo extends StatefulWidget {
  final String titulo;
  final String corpo;
  final Color cor;
  final VoidCallback onFechar;

  const _BannerNotificacaoTopo({
    required this.titulo,
    required this.corpo,
    required this.cor,
    required this.onFechar,
  });

  @override
  State<_BannerNotificacaoTopo> createState() => _BannerNotificacaoTopoState();
}

class _BannerNotificacaoTopoState extends State<_BannerNotificacaoTopo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slide;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _slide = Tween(begin: const Offset(0, -1.2), end: Offset.zero).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic),
    );
    _ctrl.forward();
    _timer = Timer(const Duration(seconds: 6), _fechar);
  }

  Future<void> _fechar() async {
    _timer?.cancel();
    if (!mounted) return;
    await _ctrl.reverse();
    widget.onFechar();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: SlideTransition(
          position: _slide,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Material(
              color: Colors.transparent,
              child: GestureDetector(
                onTap: _fechar,
                onVerticalDragEnd: (_) => _fechar(),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1F36),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: widget.cor.withValues(alpha: 0.7),
                      width: 1.5,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black38,
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: widget.cor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.notifications_active,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'HidroMonitor RS',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Text(
                                  ' · agora',
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 11,
                                  ),
                                ),
                                const Spacer(),
                                Icon(Icons.close,
                                    color: Colors.white54, size: 16),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              widget.titulo,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.corpo,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                height: 1.35,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
