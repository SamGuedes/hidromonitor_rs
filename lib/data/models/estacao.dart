import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

enum NivelAlerta { normal, atencao, alerta, emergencia, manutencao, semDados }

enum TipoEstacao { fluviometrica, meteorologica, hidrometerologica }

class Estacao {
  final String codigo;
  final String nome;
  final String local;
  final String regiao;
  final String bacia;
  final String? crepdecNome;
  final String? crepdecCodigo;
  final double? latitude;
  final double? longitude;
  final double? altitude;
  final DateTime? ultimaLeitura;
  final bool emManutencao;
  final bool visivel;
  final String? tipoOriginal;

  // Rio (HM-03 / HM-06)
  final double? nivelRio;
  final double? tendenciaNivel;
  final String? nomeRio;
  final double? areaDrenagem;
  final int? statusInundacaoCodigo; // 0=Normal, 1=Atenção, 2=Alerta, 3=Inundação
  final bool? inundacaoAtiva;
  final bool? dadoRioValido;

  // Chuva acumulada em mm (HM-03 / HM-06 / HM-08)
  final double? chuva5min;
  final double? chuva1h;
  final double? chuva3h;
  final double? chuva6h;
  final double? chuva12h;
  final double? chuva24h;
  final double? chuva48h;
  final double? chuva72h; // Calculado do histórico quando disponível
  final double? chuva168h;
  final bool? dadoChuvaValido;

  // Meteorologia (HM-03)
  final double? temperatura;
  final double? tempMaxHoje;
  final double? tempMinHoje;
  final double? tempMediaHoje;
  final double? tempMediaOntem;
  final double? tempTendencia;
  final bool? dadoTempValido;

  final double? umidade;
  final double? umidadeMediaHoje;
  final double? umidadeMediaOntem;
  final double? umidadeTendencia;
  final bool? dadoUmidadeValido;

  final double? pressaoAtmos;
  final double? pressaoMediaHoje;
  final double? pressaoMediaOntem;
  final double? pressaoTendencia;
  final bool? dadoPressaoValido;

  final double? sensacaoTermica;
  final double? sensacaoTendencia;
  final double? radiacaoSolar;
  final double? ventoVelocidadeMedia;
  final double? ventoVelocidadeMax;
  final double? ventoDirecao;
  final bool? dadoVentoValido;

  // Capacidades dos sensores
  final bool temChuva;
  final bool temRio;
  final bool temPressao;
  final bool temSensacaoTermica;
  final bool temUmidade;
  final bool temVento;

  const Estacao({
    required this.codigo,
    required this.nome,
    required this.local,
    required this.regiao,
    required this.bacia,
    this.crepdecNome,
    this.crepdecCodigo,
    this.latitude,
    this.longitude,
    this.altitude,
    this.ultimaLeitura,
    this.emManutencao = false,
    this.visivel = true,
    this.tipoOriginal,
    this.nivelRio,
    this.tendenciaNivel,
    this.nomeRio,
    this.areaDrenagem,
    this.statusInundacaoCodigo,
    this.inundacaoAtiva,
    this.dadoRioValido,
    this.chuva5min,
    this.chuva1h,
    this.chuva3h,
    this.chuva6h,
    this.chuva12h,
    this.chuva24h,
    this.chuva48h,
    this.chuva72h,
    this.chuva168h,
    this.dadoChuvaValido,
    this.temperatura,
    this.tempMaxHoje,
    this.tempMinHoje,
    this.tempMediaHoje,
    this.tempMediaOntem,
    this.tempTendencia,
    this.dadoTempValido,
    this.umidade,
    this.umidadeMediaHoje,
    this.umidadeMediaOntem,
    this.umidadeTendencia,
    this.dadoUmidadeValido,
    this.pressaoAtmos,
    this.pressaoMediaHoje,
    this.pressaoMediaOntem,
    this.pressaoTendencia,
    this.dadoPressaoValido,
    this.sensacaoTermica,
    this.sensacaoTendencia,
    this.radiacaoSolar,
    this.ventoVelocidadeMedia,
    this.ventoVelocidadeMax,
    this.ventoDirecao,
    this.dadoVentoValido,
    this.temChuva = false,
    this.temRio = false,
    this.temPressao = false,
    this.temSensacaoTermica = false,
    this.temUmidade = false,
    this.temVento = false,
  });

  /// Município/localidade principal da estação.
  String get municipio => nome.isNotEmpty ? nome : codigo;

  /// Verifica se os dados estão atrasados (> 20 min sem leitura, conforme regra da API).
  bool get dadosAtrasados {
    if (ultimaLeitura == null) return true;
    return DateTime.now().difference(ultimaLeitura!).inMinutes > 20;
  }

  /// Valor de chuva em 72h efetivo (exato quando carregado do histórico, ou estimado).
  double? get chuva72hEfetiva => chuva72h;

  /// Classificação de risco por precipitação acumulada conforme especificação:
  /// - EMERGÊNCIA: mm24 >= 80 ou mm48 >= 100 ou mm72 >= 120
  /// - ALERTA:     mm24 >= 50 ou mm48 >= 70  ou mm72 >= 90
  /// - ATENÇÃO:    mm24 >= 30 ou mm48 >= 50  ou mm72 >= 60
  /// - NORMAL:     nenhuma condição atingida
  /// Retorna sempre o maior nível atingido.
  NivelAlerta calcularRiscoChuva({double? mm72Override}) {
    if (!temChuva && chuva24h == null && chuva48h == null && mm72Override == null) {
      return NivelAlerta.semDados;
    }
    if (chuva24h == null && chuva48h == null && mm72Override == null && chuva72h == null) {
      return NivelAlerta.semDados;
    }
    final mm24 = chuva24h ?? 0;
    final mm48 = chuva48h ?? 0;
    final mm72 = mm72Override ?? chuva72h ?? 0;

    if (mm24 >= 80 || mm48 >= 100 || mm72 >= 120) return NivelAlerta.emergencia;
    if (mm24 >= 50 || mm48 >= 70 || mm72 >= 90) return NivelAlerta.alerta;
    if (mm24 >= 30 || mm48 >= 50 || mm72 >= 60) return NivelAlerta.atencao;
    return NivelAlerta.normal;
  }

  NivelAlerta get nivelRiscoChuva => calcularRiscoChuva();

  /// Descrição textual oficial da situação do rio segundo tabela da API Defesa Civil RS.
  String get statusInundacaoDescricao {
    if (emManutencao) return 'Estação em manutenção';
    if (inundacaoAtiva == false && statusInundacaoCodigo == 0) {
      return 'Sem limiar cadastrado';
    }
    if (inundacaoAtiva == true && statusInundacaoCodigo == null) {
      return 'Sem leitura de nível recente';
    }
    switch (statusInundacaoCodigo) {
      case 0:
        return 'Normalidade';
      case 1:
        return 'Atenção Inundação';
      case 2:
        return 'Alerta Inundação';
      case 3:
        return 'Inundação (Criticidade)';
      default:
        return 'Sem dados';
    }
  }

  /// Nível de alerta do rio retornado pela API (`data.rio.rio_alarmes.inundacao`).
  NivelAlerta get nivelRioAlerta {
    if (emManutencao) return NivelAlerta.manutencao;
    if (!temRio) return NivelAlerta.semDados;
    if (inundacaoAtiva == true) {
      switch (statusInundacaoCodigo) {
        case 3:
          return NivelAlerta.emergencia;
        case 2:
          return NivelAlerta.alerta;
        case 1:
          return NivelAlerta.atencao;
        case 0:
          return NivelAlerta.normal;
        default:
          return NivelAlerta.semDados;
      }
    }
    // Estação fluviométrica sem limiar cadastrado mas com leitura
    if (nivelRio != null) return NivelAlerta.normal;
    return NivelAlerta.semDados;
  }

  /// HM-08: Cruzamento entre nível do rio e precipitação acumulada -> maior severidade.
  NivelAlerta calcularNivelGeral({double? mm72Override}) {
    if (emManutencao) return NivelAlerta.manutencao;
    final r = nivelRioAlerta;
    final c = calcularRiscoChuva(mm72Override: mm72Override);
    final valores = [r, c];
    if (valores.contains(NivelAlerta.emergencia)) return NivelAlerta.emergencia;
    if (valores.contains(NivelAlerta.alerta)) return NivelAlerta.alerta;
    if (valores.contains(NivelAlerta.atencao)) return NivelAlerta.atencao;
    if (valores.contains(NivelAlerta.normal)) return NivelAlerta.normal;
    return NivelAlerta.semDados;
  }

  NivelAlerta get nivelGeral => calcularNivelGeral();

  /// Descrição do potencial risco de alagamento resultante do cruzamento rio × chuva (HM-08).
  String descricaoRiscoAlagamento({double? mm72Override}) {
    final nivel = calcularNivelGeral(mm72Override: mm72Override);
    final rio = nivelRioAlerta;
    final chuva = calcularRiscoChuva(mm72Override: mm72Override);

    if (emManutencao) {
      return 'Estação em manutenção programada. Indicadores temporariamente suspensos.';
    }

    final ambosElevados = (rio == NivelAlerta.alerta || rio == NivelAlerta.emergencia) &&
        (chuva == NivelAlerta.alerta || chuva == NivelAlerta.emergencia);

    if (ambosElevados) {
      return 'Alto potencial de alagamento: nível elevado do rio combinado com chuva intensa acumulada.';
    }

    switch (nivel) {
      case NivelAlerta.emergencia:
        return rio == NivelAlerta.emergencia
            ? 'Potencial crítico de inundação por elevação do nível do rio acima da cota de inundação.'
            : 'Potencial crítico de alagamento devido ao volume extremo de precipitação acumulada.';
      case NivelAlerta.alerta:
        return rio == NivelAlerta.alerta
            ? 'Risco elevado: rio atingiu cota de alerta. Acompanhe a evolução nas próximas horas.'
            : 'Risco elevado de alagamentos pontuais pela chuva acumulada em nível de alerta.';
      case NivelAlerta.atencao:
        return 'Situação de atenção: monitoramento reforçado recomendado devido à elevação dos indicadores.';
      case NivelAlerta.normal:
        return 'Condições dentro dos parâmetros de normalidade no cruzamento entre rio e precipitação.';
      case NivelAlerta.manutencao:
        return 'Estação em manutenção.';
      case NivelAlerta.semDados:
        return 'Dados insuficientes para avaliar o risco de alagamento neste momento.';
    }
  }

  TipoEstacao get tipo {
    if (temRio && (temChuva || temUmidade || temperatura != null)) {
      return TipoEstacao.hidrometerologica;
    }
    if (temRio) return TipoEstacao.fluviometrica;
    return TipoEstacao.meteorologica;
  }

  bool get possuiDadoNaoHomologado {
    return dadoRioValido == false ||
        dadoChuvaValido == false ||
        dadoTempValido == false ||
        dadoUmidadeValido == false ||
        dadoPressaoValido == false ||
        dadoVentoValido == false;
  }

  factory Estacao.fromJson(Map<String, dynamic> json) {
    final nameObj = _asMap(json['name']);
    final pos = _asMap(json['position']);
    final data = _asMap(json['data']);
    final filter = _asMap(_asMap(json['filter'])['relacao']);
    final resourceEstado = _asMap(_asMap(_asMap(json['resource'])['estacao'])['estado']);
    final crepdec = _asMap(_asMap(_asMap(pos['filtros'])['outros'])['crepdec']);

    // Rio
    final rio = _asMap(data['rio']);
    final inundacao = _asMap(_asMap(rio['rio_alarmes'])['inundacao']);

    // Chuva
    final chuva = _asMap(data['chuva']);
    final acumulado = _asMap(chuva['acumulado']);

    // Temperatura
    final temp = _asMap(data['temperatura']);
    final tempHist = _asMap(temp['historico']);
    final tempHoje = _asMap(tempHist['diaatual']);
    final tempOntem = _asMap(tempHist['diaanterior']);

    // Umidade
    final umid = _asMap(data['umidade']);
    final umidHist = _asMap(umid['historico']);
    final umidHoje = _asMap(umidHist['diaatual']);
    final umidOntem = _asMap(umidHist['diaanterior']);

    // Pressão
    final pres = _asMap(data['pressaoatmos']);
    final presHist = _asMap(pres['historico']);
    final presHoje = _asMap(presHist['diaatual']);
    final presOntem = _asMap(presHist['diaanterior']);

    // Outros
    final sens = _asMap(data['senstermica']);
    final rad = _asMap(data['radiacaosolar']);
    final vento = _asMap(data['vento']);

    DateTime? ultimaLeitura;
    final ts = json['timestamp'];
    if (ts is String && ts.isNotEmpty) {
      ultimaLeitura = DateTime.tryParse(ts);
    }

    final general = (nameObj['general'] ?? '').toString().trim();
    final prefix = (nameObj['prefix'] ?? '').toString().trim();
    final local = (nameObj['local'] ?? '').toString().trim();
    final codigo = (json['codigo'] ?? prefix).toString().trim();

    final nomeLimpo = general.isNotEmpty
        ? (local.isNotEmpty && local.toLowerCase() != general.toLowerCase()
            ? '$general — $local'
            : general)
        : codigo;

    return Estacao(
      codigo: codigo,
      nome: nomeLimpo,
      local: local.isNotEmpty ? local : general,
      regiao: (pos['regiao'] ?? '').toString().trim(),
      bacia: (pos['bacia'] ?? '').toString().trim(),
      crepdecNome: _valString(crepdec['nome']),
      crepdecCodigo: _valString(crepdec['codigo']),
      latitude: _toDouble(pos['latitude']),
      longitude: _toDouble(pos['longitude']),
      altitude: _toDouble(pos['altitude']),
      ultimaLeitura: ultimaLeitura,
      emManutencao: _valBool(resourceEstado['manutencao']) == true,
      visivel: _toBool(json['show'], defaultValue: true),
      tipoOriginal: json['type']?.toString(),

      // Rio
      nivelRio: _valDouble(rio['rio_nivel']),
      tendenciaNivel: _valDouble(rio['rio_nivel_tendencia']),
      nomeRio: _valString(rio['rio_nome']),
      areaDrenagem: _valDouble(rio['rio_area_drenagem']),
      statusInundacaoCodigo: _valInt(inundacao['status']),
      inundacaoAtiva: _valBool(inundacao['ativo']),
      dadoRioValido: _valBool(_asMap(_asMap(rio['homologacao'])['relacao'])['valido']),

      // Chuva
      chuva5min: _valDouble(acumulado['min005']),
      chuva1h: _valDouble(acumulado['h001']),
      chuva3h: _valDouble(acumulado['h003']),
      chuva6h: _valDouble(acumulado['h006']),
      chuva12h: _valDouble(acumulado['h012']),
      chuva24h: _valDouble(acumulado['h024']),
      chuva48h: _valDouble(acumulado['h048']),
      chuva168h: _valDouble(acumulado['h168']),
      dadoChuvaValido: _valBool(_asMap(_asMap(chuva['homologacao'])['relacao'])['valido']),

      // Temperatura
      temperatura: _valDouble(temp['atual']),
      tempMaxHoje: _valDouble(tempHoje['maxima']),
      tempMinHoje: _valDouble(tempHoje['minima']),
      tempMediaHoje: _valDouble(tempHoje['media']),
      tempMediaOntem: _valDouble(tempOntem['media']),
      tempTendencia: _valDouble(temp['tendencia']),
      dadoTempValido: _valBool(_asMap(_asMap(temp['homologacao'])['relacao'])['valido']),

      // Umidade
      umidade: _valDouble(umid['atual']),
      umidadeMediaHoje: _valDouble(umidHoje['media']),
      umidadeMediaOntem: _valDouble(umidOntem['media']),
      umidadeTendencia: _valDouble(umid['tendencia']),
      dadoUmidadeValido: _valBool(_asMap(_asMap(umid['homologacao'])['relacao'])['valido']),

      // Pressão
      pressaoAtmos: _valDouble(pres['atual']),
      pressaoMediaHoje: _valDouble(presHoje['media']),
      pressaoMediaOntem: _valDouble(presOntem['media']),
      pressaoTendencia: _valDouble(pres['tendencia']),
      dadoPressaoValido: _valBool(_asMap(_asMap(pres['homologacao'])['relacao'])['valido']),

      // Outros meteo
      sensacaoTermica: _valDouble(sens['atual']),
      sensacaoTendencia: _valDouble(sens['tendencia']),
      radiacaoSolar: _valDouble(rad['atual']),
      ventoVelocidadeMedia: _valDouble(vento['velocidade_media']),
      ventoVelocidadeMax: _valDouble(vento['velocidade_maxima']),
      ventoDirecao: _valDouble(vento['direcao']),
      dadoVentoValido: _valBool(_asMap(_asMap(vento['homologacao'])['relacao'])['valido']),

      // Capacidades
      temChuva: _toBool(filter['tem_chuva_acumulada']),
      temRio: _toBool(filter['tem_nivel_do_rio']),
      temPressao: _toBool(filter['tem_pressao_atmosferica']),
      temSensacaoTermica: _toBool(filter['tem_sensacao_termica']),
      temUmidade: _toBool(filter['tem_umidade']),
      temVento: _toBool(filter['tem_vento']),
    );
  }

  static Map<String, dynamic> _asMap(dynamic v) =>
      v is Map<String, dynamic> ? v : const {};

  static double? _valDouble(dynamic wrapper) =>
      wrapper is Map ? _toDouble(wrapper['value']) : _toDouble(wrapper);

  static int? _valInt(dynamic wrapper) {
    final v = wrapper is Map ? wrapper['value'] : wrapper;
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  static bool? _valBool(dynamic wrapper) {
    final v = wrapper is Map ? wrapper['value'] : wrapper;
    if (v == null) return null;
    if (v is bool) return v;
    if (v is String) {
      if (v.toLowerCase() == 'true') return true;
      if (v.toLowerCase() == 'false') return false;
    }
    return null;
  }

  static String? _valString(dynamic wrapper) {
    final v = wrapper is Map ? wrapper['value'] : wrapper;
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static bool _toBool(dynamic value, {bool defaultValue = false}) {
    if (value is bool) return value;
    if (value is String) {
      final low = value.toLowerCase().trim();
      if (low == 'true' || low == '1') return true;
      if (low == 'false' || low == '0') return false;
    }
    if (value is num) return value != 0;
    return defaultValue;
  }
}

extension NivelAlertaExt on NivelAlerta {
  Color get cor {
    switch (this) {
      case NivelAlerta.normal:
        return AppTheme.corNormal;
      case NivelAlerta.atencao:
        return AppTheme.corAtencao;
      case NivelAlerta.alerta:
        return AppTheme.corAlerta;
      case NivelAlerta.emergencia:
        return AppTheme.corEmergencia;
      case NivelAlerta.manutencao:
        return AppTheme.corManutencao;
      case NivelAlerta.semDados:
        return Colors.grey;
    }
  }

  String get label {
    switch (this) {
      case NivelAlerta.normal:
        return 'Normal';
      case NivelAlerta.atencao:
        return 'Atenção';
      case NivelAlerta.alerta:
        return 'Alerta';
      case NivelAlerta.emergencia:
        return 'Emergência';
      case NivelAlerta.manutencao:
        return 'Manutenção';
      case NivelAlerta.semDados:
        return 'Sem dados';
    }
  }

  int get severidade {
    switch (this) {
      case NivelAlerta.emergencia:
        return 5;
      case NivelAlerta.alerta:
        return 4;
      case NivelAlerta.atencao:
        return 3;
      case NivelAlerta.normal:
        return 2;
      case NivelAlerta.manutencao:
        return 1;
      case NivelAlerta.semDados:
        return 0;
    }
  }

  IconData get icone {
    switch (this) {
      case NivelAlerta.normal:
        return Icons.check_circle_outline;
      case NivelAlerta.atencao:
        return Icons.warning_amber_rounded;
      case NivelAlerta.alerta:
        return Icons.warning_rounded;
      case NivelAlerta.emergencia:
        return Icons.crisis_alert_rounded;
      case NivelAlerta.manutencao:
        return Icons.build_circle_outlined;
      case NivelAlerta.semDados:
        return Icons.cloud_off_outlined;
    }
  }
}

extension TipoEstacaoExt on TipoEstacao {
  String get label {
    switch (this) {
      case TipoEstacao.fluviometrica:
        return 'Fluviométrica';
      case TipoEstacao.meteorologica:
        return 'Meteorológica';
      case TipoEstacao.hidrometerologica:
        return 'Hidrometeorológica';
    }
  }

  IconData get icone {
    switch (this) {
      case TipoEstacao.fluviometrica:
        return Icons.water;
      case TipoEstacao.meteorologica:
        return Icons.cloud;
      case TipoEstacao.hidrometerologica:
        return Icons.water_drop;
    }
  }
}
