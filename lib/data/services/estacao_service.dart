import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/api_constants.dart';
import '../models/estacao.dart';
import '../models/historico_ponto.dart';
import 'auth_service.dart';
import 'notificacao_service.dart';

enum EstadoCarregamento { inicial, carregando, sucesso, erro }

class EstacaoService extends ChangeNotifier {
  final http.Client _client;
  AuthService? _authService;

  List<Estacao> _estacoes = [];
  EstadoCarregamento _estado = EstadoCarregamento.inicial;
  String? _mensagemErro;
  DateTime? _ultimaAtualizacao;
  DateTime? _proximaAtualizacao;
  bool _carregandoHistorico = false;
  String? _erroHistorico;
  bool _autoRefreshAtivo = true;
  Timer? _timer;

  EstacaoService({http.Client? client, AuthService? authService})
      : _client = client ?? http.Client(),
        _authService = authService;

  void vincularAuth(AuthService auth) {
    _authService = auth;
  }

  List<Estacao> get estacoes => _estacoes;
  EstadoCarregamento get estado => _estado;
  String? get mensagemErro => _mensagemErro;
  DateTime? get ultimaAtualizacao => _ultimaAtualizacao;
  DateTime? get proximaAtualizacao => _proximaAtualizacao;
  bool get carregandoHistorico => _carregandoHistorico;
  String? get erroHistorico => _erroHistorico;
  bool get estaCarregando => _estado == EstadoCarregamento.carregando;
  bool get autoRefreshAtivo => _autoRefreshAtivo;

  int get totalAtrasadas => _estacoes.where((e) => e.dadosAtrasados).length;
  int get totalEmManutencao => _estacoes.where((e) => e.emManutencao).length;

  void iniciarAutoRefresh({Set<String> Function()? obterFavoritos}) {
    _timer?.cancel();
    if (!_autoRefreshAtivo) return;
    _timer = Timer.periodic(const Duration(minutes: 5), (_) {
      carregarEstacoes(favoritosParaNotificar: obterFavoritos?.call());
    });
  }

  void alternarAutoRefresh(bool ativo, {Set<String> Function()? obterFavoritos}) {
    _autoRefreshAtivo = ativo;
    if (ativo) {
      iniciarAutoRefresh(obterFavoritos: obterFavoritos);
    } else {
      _timer?.cancel();
    }
    notifyListeners();
  }

  Future<void> carregarEstacoes({Set<String>? favoritosParaNotificar}) async {
    _estado = EstadoCarregamento.carregando;
    _mensagemErro = null;
    notifyListeners();

    try {
      final headers = _authService?.headersSeguro ??
          const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          };

      final response = await _client
          .post(
            Uri.parse(ApiConstants.graphqlUrl),
            headers: headers,
            body: jsonEncode({'query': ApiConstants.queryTagsData}),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 429) {
        throw Exception(
          'Limite de requisições atingido (120/min). Aguarde alguns segundos e tente novamente.',
        );
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Serviço temporariamente indisponível (HTTP ${response.statusCode}).',
        );
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['errors'] != null) {
        final erros = json['errors'] as List;
        final msg = erros.isNotEmpty
            ? (erros.first['message'] ?? 'Erro GraphQL')
            : 'Erro GraphQL';
        throw Exception('Erro na consulta à API: $msg');
      }

      final data = json['data']?['tags_data'];
      if (data == null) {
        throw Exception('A API não retornou dados de estações no momento.');
      }

      final lista = (data['qualle_meteorologia'] as List<dynamic>? ?? [])
          .map((e) => Estacao.fromJson(e as Map<String, dynamic>))
          .where((e) => e.visivel)
          .toList();

      // Ordena priorizando maior severidade de alerta, depois nome
      lista.sort((a, b) {
        final cmp = b.nivelGeral.severidade.compareTo(a.nivelGeral.severidade);
        if (cmp != 0) return cmp;
        return a.nome.compareTo(b.nome);
      });

      _estacoes = lista;
      _ultimaAtualizacao = DateTime.now();

      final proxAtual = data['proximaAtualizacaoEm'];
      if (proxAtual != null) {
        _proximaAtualizacao = DateTime.tryParse(proxAtual.toString())?.toLocal();
      }

      _estado = EstadoCarregamento.sucesso;

      if (favoritosParaNotificar != null && favoritosParaNotificar.isNotEmpty) {
        unawaited(
          NotificacaoService.verificarFavoritos(_estacoes, favoritosParaNotificar),
        );
      }
    } on TimeoutException {
      _estado = EstadoCarregamento.erro;
      _mensagemErro =
          'Tempo de resposta esgotado. O serviço da Defesa Civil RS pode estar lento ou indisponível.';
    } catch (e) {
      _estado = EstadoCarregamento.erro;
      final txt = e.toString();
      _mensagemErro = txt.contains('SocketException') || txt.contains('ClientException')
          ? 'Sem conexão com a internet. Verifique sua rede e tente novamente.'
          : txt.replaceFirst('Exception: ', '');
    }

    notifyListeners();
  }

  Future<List<HistoricoPonto>> buscarHistorico({
    required String codigoEstacao,
    required DateTime inicio,
    required DateTime fim,
    String intervalo = 'HOUR_1',
  }) async {
    _carregandoHistorico = true;
    _erroHistorico = null;
    notifyListeners();

    // A API limita o histórico aos últimos 3 meses (~89 dias para margem segura)
    final limiteMinimo = DateTime.now().subtract(const Duration(days: 89));
    final inicioAjustado = inicio.isBefore(limiteMinimo) ? limiteMinimo : inicio;

    String fmt(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:00';

    try {
      final headers = _authService?.headersSeguro ??
          const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          };

      final response = await _client
          .post(
            Uri.parse(ApiConstants.graphqlUrl),
            headers: headers,
            body: jsonEncode({
              'query': ApiConstants.queryHistoric,
              'variables': {
                'stationCode': codigoEstacao,
                'startDate': fmt(inicioAjustado),
                'endDate': fmt(fim),
                'interval': intervalo,
              },
            }),
          )
          .timeout(const Duration(seconds: 25));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['errors'] != null) {
          _erroHistorico = 'Não foi possível carregar a série histórica.';
        } else {
          final historic = json['data']?['historic'];
          if (historic is Map) {
            final items = historic['items'] as List<dynamic>? ?? [];
            _carregandoHistorico = false;
            notifyListeners();
            return items
                .map((e) => HistoricoPonto.fromJson(e as Map<String, dynamic>))
                .toList();
          }
        }
      } else {
        _erroHistorico = 'Erro HTTP ${response.statusCode} ao buscar histórico.';
      }
    } on TimeoutException {
      _erroHistorico = 'Tempo esgotado ao consultar série histórica.';
    } catch (e) {
      _erroHistorico = e.toString().contains('SocketException')
          ? 'Sem conexão com a internet para carregar o histórico.'
          : 'Erro inesperado ao consultar histórico.';
    }

    _carregandoHistorico = false;
    notifyListeners();
    return [];
  }

  /// Calcula a chuva acumulada exata das últimas 72h usando a consulta `historic`.
  Future<double?> buscarChuva72h(String codigoEstacao) async {
    final agora = DateTime.now();
    final inicio = agora.subtract(const Duration(hours: 72));
    final pontos = await buscarHistorico(
      codigoEstacao: codigoEstacao,
      inicio: inicio,
      fim: agora,
      intervalo: 'HOUR_3',
    );
    if (pontos.isEmpty) return null;
    double soma = 0;
    bool temValor = false;
    for (final p in pontos) {
      if (p.chuvaMm != null) {
        soma += p.chuvaMm!;
        temValor = true;
      }
    }
    return temValor ? soma : null;
  }

  List<Estacao> filtrar({
    String? busca,
    String? municipio,
    String? regiao,
    String? bacia,
    TipoEstacao? tipo,
    NivelAlerta? alerta,
    bool apenasComRio = false,
  }) {
    return _estacoes.where((e) {
      if (busca != null && busca.trim().isNotEmpty) {
        final q = busca.trim().toLowerCase();
        final match = e.nome.toLowerCase().contains(q) ||
            e.local.toLowerCase().contains(q) ||
            e.regiao.toLowerCase().contains(q) ||
            e.bacia.toLowerCase().contains(q) ||
            (e.crepdecNome?.toLowerCase().contains(q) ?? false) ||
            e.codigo.toLowerCase().contains(q);
        if (!match) return false;
      }
      if (municipio != null && e.municipio != municipio) return false;
      if (regiao != null && e.regiao != regiao) return false;
      if (bacia != null && e.bacia != bacia) return false;
      if (tipo != null && e.tipo != tipo) return false;
      if (alerta != null && e.nivelGeral != alerta) return false;
      if (apenasComRio && !e.temRio) return false;
      return true;
    }).toList();
  }

  List<String> get municipiosDisponiveis {
    final set = <String>{};
    for (final e in _estacoes) {
      if (e.municipio.isNotEmpty) set.add(e.municipio);
    }
    return set.toList()..sort();
  }

  List<String> get regioesDisponiveis {
    final set = <String>{};
    for (final e in _estacoes) {
      if (e.regiao.isNotEmpty) set.add(e.regiao);
    }
    return set.toList()..sort();
  }

  List<String> get baciasDisponiveis {
    final set = <String>{};
    for (final e in _estacoes) {
      if (e.bacia.isNotEmpty) set.add(e.bacia);
    }
    return set.toList()..sort();
  }

  Map<NivelAlerta, int> get resumoAlertas {
    final map = <NivelAlerta, int>{};
    for (final e in _estacoes) {
      map[e.nivelGeral] = (map[e.nivelGeral] ?? 0) + 1;
    }
    return map;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _client.close();
    super.dispose();
  }
}
