import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/estacao.dart';
import '../../../data/models/historico_ponto.dart';

class GraficoHistoricoWidget extends StatefulWidget {
  final List<HistoricoPonto> historico;
  final Estacao estacao;

  const GraficoHistoricoWidget({
    super.key,
    required this.historico,
    required this.estacao,
  });

  @override
  State<GraficoHistoricoWidget> createState() => _GraficoHistoricoWidgetState();
}

class _GraficoHistoricoWidgetState extends State<GraficoHistoricoWidget> {
  String _variavel = 'nivel';

  List<String> get _variaveis {
    final vars = <String>[];
    if (widget.estacao.temRio) vars.add('nivel');
    if (widget.estacao.temChuva) vars.add('chuva');
    if (widget.estacao.temperatura != null) vars.add('temperatura');
    if (widget.estacao.temUmidade) vars.add('umidade');
    return vars.isEmpty ? ['chuva'] : vars;
  }

  @override
  void initState() {
    super.initState();
    _variavel = _variaveis.first;
  }

  List<FlSpot> get _pontos {
    final lista = <FlSpot>[];
    for (int i = 0; i < widget.historico.length; i++) {
      final p = widget.historico[i];
      final y = switch (_variavel) {
        'nivel' => p.nivelRio,
        'chuva' => p.chuvaMm,
        'temperatura' => p.tempMedia,
        'umidade' => p.umidRel,
        _ => null,
      };
      if (y != null) lista.add(FlSpot(i.toDouble(), y));
    }
    return lista;
  }

  String get _unidade => switch (_variavel) {
        'nivel' => 'm',
        'chuva' => 'mm',
        'temperatura' => '°C',
        'umidade' => '%',
        _ => '',
      };

  String get _titulo => switch (_variavel) {
        'nivel' => 'Nível do rio (m)',
        'chuva' => 'Precipitação por bloco (mm)',
        'temperatura' => 'Temperatura média (°C)',
        'umidade' => 'Umidade relativa (%)',
        _ => _variavel,
      };

  Color get _cor => switch (_variavel) {
        'nivel' => AppTheme.azulMarinho,
        'chuva' => Colors.blue,
        'temperatura' => Colors.deepOrange,
        'umidade' => Colors.teal,
        _ => AppTheme.laranja,
      };

  @override
  Widget build(BuildContext context) {
    final pontos = _pontos;
    final labels = {
      'nivel': 'Nível do rio',
      'chuva': 'Chuva',
      'temperatura': 'Temperatura',
      'umidade': 'Umidade',
    };

    double? minY;
    double? maxY;
    if (pontos.isNotEmpty) {
      final ys = pontos.map((p) => p.y);
      final lo = ys.reduce((a, b) => a < b ? a : b);
      final hi = ys.reduce((a, b) => a > b ? a : b);
      final pad = (hi - lo).abs() < 0.1 ? 1.0 : (hi - lo) * 0.15;
      minY = (lo - pad).clamp(_variavel == 'chuva' ? 0.0 : double.negativeInfinity, double.infinity);
      maxY = hi + pad;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: _variaveis
              .map((v) => ChoiceChip(
                    label: Text(labels[v] ?? v),
                    selected: _variavel == v,
                    onSelected: (s) {
                      if (s) setState(() => _variavel = v);
                    },
                  ))
              .toList(),
        ),
        const SizedBox(height: 14),
        Text(
          '$_titulo · Horário de Brasília',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        const SizedBox(height: 10),
        if (pontos.isEmpty)
          Container(
            height: 180,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Text('Sem dados para esta variável no período.'),
            ),
          )
        else
          Container(
            height: 230,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
            child: LineChart(
              LineChartData(
                minY: minY,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: Colors.grey.shade200,
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 48,
                      getTitlesWidget: (v, _) => Text(
                        '${v.toStringAsFixed(1)} $_unidade',
                        style: const TextStyle(
                            fontSize: 9, color: Color(0xFF566477)),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      interval: (widget.historico.length / 4)
                          .ceilToDouble()
                          .clamp(1, double.infinity),
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= widget.historico.length) {
                          return const SizedBox.shrink();
                        }
                        final ts = widget.historico[idx].timestamp;
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            DateFormat('dd/MM\nHH:mm').format(ts),
                            style: const TextStyle(
                                fontSize: 9, color: Color(0xFF566477)),
                            textAlign: TextAlign.center,
                          ),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: pontos,
                    isCurved: true,
                    color: _cor,
                    barWidth: 2.5,
                    dotData: FlDotData(show: pontos.length <= 15),
                    belowBarData: BarAreaData(
                      show: true,
                      color: _cor.withOpacity(0.12),
                    ),
                  ),
                ],
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (spots) => spots.map((s) {
                      final idx = s.x.toInt().clamp(0, widget.historico.length - 1);
                      final ts = widget.historico[idx].timestamp;
                      return LineTooltipItem(
                        '${DateFormat('dd/MM HH:mm').format(ts)}\n${s.y.toStringAsFixed(2)} $_unidade',
                        const TextStyle(color: Colors.white, fontSize: 11),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        if (pontos.isNotEmpty) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              _StatCard(
                'Mínimo',
                '${pontos.map((p) => p.y).reduce((a, b) => a < b ? a : b).toStringAsFixed(2)} $_unidade',
              ),
              const SizedBox(width: 8),
              _StatCard(
                'Máximo',
                '${pontos.map((p) => p.y).reduce((a, b) => a > b ? a : b).toStringAsFixed(2)} $_unidade',
              ),
              const SizedBox(width: 8),
              _StatCard('Leituras', '${pontos.length}'),
            ],
          ),
        ],
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String valor;
  const _StatCard(this.label, this.valor);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6),
          ],
        ),
        child: Column(
          children: [
            Text(
              valor,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: AppTheme.azulMarinho,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: Color(0xFF566477)),
            ),
          ],
        ),
      ),
    );
  }
}
