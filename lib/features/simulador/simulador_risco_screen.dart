import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/estacao.dart';
import '../../data/services/notificacao_service.dart';

/// Feature extra: Simulador interativo "E se chover mais?"
/// Usa a mesma lógica oficial do modelo [Estacao] para demonstrar em tempo real
/// como os limiares de chuva (24h/48h/72h) e o nível do rio mudam o risco.
class SimuladorRiscoScreen extends StatefulWidget {
  const SimuladorRiscoScreen({super.key});

  @override
  State<SimuladorRiscoScreen> createState() => _SimuladorRiscoScreenState();
}

class _SimuladorRiscoScreenState extends State<SimuladorRiscoScreen> {
  double _mm24 = 15;
  double _mm48 = 25;
  double _mm72 = 35;
  int _statusRio = 0; // 0=Normal, 1=Atenção, 2=Alerta, 3=Inundação

  Estacao get _estacaoSimulada => Estacao(
        codigo: 'SIM-RS',
        nome: 'Cenário Simulado',
        local: 'Simulação interativa',
        regiao: 'Rio Grande do Sul',
        bacia: 'Simulação',
        temRio: true,
        temChuva: true,
        inundacaoAtiva: true,
        statusInundacaoCodigo: _statusRio,
        chuva24h: _mm24,
        chuva48h: _mm48,
        chuva72h: _mm72,
      );

  String _recomendacao(NivelAlerta nivel) {
    switch (nivel) {
      case NivelAlerta.emergencia:
        return 'Evite áreas alagáveis, desligue a energia se houver risco de invasão de água e siga comunicados da Defesa Civil (199) ou Bombeiros (193).';
      case NivelAlerta.alerta:
        return 'Prepare documentos e itens essenciais, acompanhe o nível do rio e mantenha atenção redobrada em encostas e margens.';
      case NivelAlerta.atencao:
        return 'Acompanhe as próximas atualizações das estações da sua região e evite atravessar vias com acúmulo de água.';
      default:
        return 'Situação dentro da normalidade. Nenhuma ação preventiva imediata necessária.';
    }
  }

  List<String> _regrasAtivadas() {
    final regras = <String>[];
    if (_mm24 >= 80) {
      regras.add('mm24 ≥ 80 mm (Emergência)');
    } else if (_mm24 >= 50) {
      regras.add('mm24 ≥ 50 mm (Alerta)');
    } else if (_mm24 >= 30) {
      regras.add('mm24 ≥ 30 mm (Atenção)');
    }

    if (_mm48 >= 100) {
      regras.add('mm48 ≥ 100 mm (Emergência)');
    } else if (_mm48 >= 70) {
      regras.add('mm48 ≥ 70 mm (Alerta)');
    } else if (_mm48 >= 50) {
      regras.add('mm48 ≥ 50 mm (Atenção)');
    }

    if (_mm72 >= 120) {
      regras.add('mm72 ≥ 120 mm (Emergência)');
    } else if (_mm72 >= 90) {
      regras.add('mm72 ≥ 90 mm (Alerta)');
    } else if (_mm72 >= 60) {
      regras.add('mm72 ≥ 60 mm (Atenção)');
    }

    if (_statusRio > 0) {
      regras.add('Rio: ${_estacaoSimulada.statusInundacaoDescricao}');
    }
    return regras;
  }

  @override
  Widget build(BuildContext context) {
    final estacao = _estacaoSimulada;
    final nivel = estacao.nivelGeral;
    final regras = _regrasAtivadas();

    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      appBar: AppBar(
        title: const Text('Simulador de Cenário'),
        actions: [
          IconButton(
            tooltip: 'Zerar simulação',
            icon: const Icon(Icons.restart_alt),
            onPressed: () => setState(() {
              _mm24 = 0;
              _mm48 = 0;
              _mm72 = 0;
              _statusRio = 0;
            }),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Cartão dinâmico de resultado que muda de cor em tempo real
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [nivel.cor, nivel.cor.withValues(alpha: 0.78)],
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: nivel.cor.withValues(alpha: 0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(nivel.icone, color: Colors.white, size: 30),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'RESULTADO DO CRUZAMENTO',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                          Text(
                            nivel.label.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  estacao.descricaoRiscoAlagamento(),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
                const SizedBox(height: 10),
                if (regras.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: regras
                        .map((r) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                r,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Atalhos rápidos de cenário para demonstração
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                label: const Text('Normal'),
                onPressed: () => setState(() {
                  _mm24 = 10;
                  _mm48 = 15;
                  _mm72 = 20;
                  _statusRio = 0;
                }),
              ),
              ActionChip(
                label: const Text('Chuva Atenção'),
                onPressed: () => setState(() {
                  _mm24 = 36;
                  _mm48 = 45;
                  _mm72 = 55;
                  _statusRio = 0;
                }),
              ),
              ActionChip(
                label: const Text('Rio + Chuva Alerta'),
                onPressed: () => setState(() {
                  _mm24 = 58;
                  _mm48 = 75;
                  _mm72 = 92;
                  _statusRio = 2;
                }),
              ),
              ActionChip(
                label: const Text('Emergência Crítica'),
                onPressed: () => setState(() {
                  _mm24 = 95;
                  _mm48 = 120;
                  _mm72 = 145;
                  _statusRio = 3;
                }),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Sliders interativos de chuva
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE8EEF7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Precipitação acumulada',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppTheme.azulMarinho,
                  ),
                ),
                const SizedBox(height: 8),
                _SliderChuva(
                  label: 'Últimas 24h (mm24)',
                  valor: _mm24,
                  max: 120,
                  limites: '30 / 50 / 80 mm',
                  onChanged: (v) => setState(() {
                    _mm24 = v;
                    if (_mm48 < v) _mm48 = v;
                    if (_mm72 < _mm48) _mm72 = _mm48;
                  }),
                ),
                _SliderChuva(
                  label: 'Últimas 48h (mm48)',
                  valor: _mm48,
                  max: 150,
                  limites: '50 / 70 / 100 mm',
                  onChanged: (v) => setState(() {
                    _mm48 = v;
                    if (_mm72 < v) _mm72 = v;
                  }),
                ),
                _SliderChuva(
                  label: 'Últimas 72h (mm72)',
                  valor: _mm72,
                  max: 180,
                  limites: '60 / 90 / 120 mm',
                  onChanged: (v) => setState(() => _mm72 = v),
                ),
                const Divider(height: 24),
                const Text(
                  'Cota do rio (API Defesa Civil RS)',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppTheme.azulMarinho,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    (0, 'Normalidade', AppTheme.corNormal),
                    (1, 'Atenção', AppTheme.corAtencao),
                    (2, 'Alerta', AppTheme.corAlerta),
                    (3, 'Inundação', AppTheme.corEmergencia),
                  ].map((item) {
                    return ChoiceChip(
                      label: Text(item.$2),
                      selected: _statusRio == item.$1,
                      selectedColor: item.$3.withValues(alpha: 0.2),
                      onSelected: (_) => setState(() => _statusRio = item.$1),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Orientação prática para o cenário simulado
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: nivel.cor.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Orientação preventiva (indicativa)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  _recomendacao(nivel),
                  style: const TextStyle(fontSize: 13, color: Color(0xFF4D5870)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: nivel.cor),
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('Disparar notificação deste cenário'),
              onPressed: () async {
                await NotificacaoService.mostrarNotificacaoTeste(
                  context: context,
                  estacao: estacao,
                );
                if (!kIsWeb && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Notificação simulada disparada!'),
                    ),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SliderChuva extends StatelessWidget {
  final String label;
  final double valor;
  final double max;
  final String limites;
  final ValueChanged<double> onChanged;

  const _SliderChuva({
    required this.label,
    required this.valor,
    required this.max,
    required this.limites,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 13)),
            ),
            Text(
              '${valor.toStringAsFixed(0)} mm',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.azulMarinho,
              ),
            ),
          ],
        ),
        Slider(
          value: valor,
          min: 0,
          max: max,
          divisions: max.toInt(),
          activeColor: AppTheme.azulMarinho,
          onChanged: onChanged,
        ),
        Text(
          'Limiares: $limites',
          style: const TextStyle(fontSize: 10, color: Color(0xFF7B8798)),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
