class HistoricoPonto {
  final DateTime timestamp;
  final String codigo;
  final double? nivelRio;
  final double? rioVariacao;
  final double? chuvaMm;
  final double? chuvaTotal;
  final double? chuvaTaxaMed;
  final double? chuvaTaxaMax;
  final double? tempMedia;
  final double? sensTermica;
  final double? umidRel;
  final double? presAtmos;
  final double? ventoVelMed;
  final double? ventoVelMax;
  final double? ventoDir;
  final double? radiacao;

  const HistoricoPonto({
    required this.timestamp,
    required this.codigo,
    this.nivelRio,
    this.rioVariacao,
    this.chuvaMm,
    this.chuvaTotal,
    this.chuvaTaxaMed,
    this.chuvaTaxaMax,
    this.tempMedia,
    this.sensTermica,
    this.umidRel,
    this.presAtmos,
    this.ventoVelMed,
    this.ventoVelMax,
    this.ventoDir,
    this.radiacao,
  });

  factory HistoricoPonto.fromJson(Map<String, dynamic> json) {
    return HistoricoPonto(
      timestamp: DateTime.parse(json['ts'].toString()),
      codigo: (json['codigo'] ?? '').toString(),
      nivelRio: _d(json['rio_nivel']),
      rioVariacao: _d(json['rio_variacao']),
      chuvaMm: _d(json['chuva_mm']),
      chuvaTotal: _d(json['chuva_total']),
      chuvaTaxaMed: _d(json['chuva_taxa_med']),
      chuvaTaxaMax: _d(json['chuva_taxa_max']),
      tempMedia: _d(json['temp_media']),
      sensTermica: _d(json['sens_termica']),
      umidRel: _d(json['umid_rel']),
      presAtmos: _d(json['pres_atmos']),
      ventoVelMed: _d(json['vento_vel_med']),
      ventoVelMax: _d(json['vento_vel_max']),
      ventoDir: _d(json['vento_dir']),
      radiacao: _d(json['radiacao']),
    );
  }

  static double? _d(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }
}
