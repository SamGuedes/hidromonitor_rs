import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/estacao.dart';
import '../../../data/models/historico_ponto.dart';
import '../../../data/services/estacao_service.dart';
import '../../../data/services/favoritos_service.dart';
import '../../../data/services/notificacao_service.dart';
import '../widgets/grafico_historico_widget.dart';
import '../widgets/indicador_risco_widget.dart';

class DetalheEstacaoScreen extends StatefulWidget {
  final Estacao estacao;
  const DetalheEstacaoScreen({super.key, required this.estacao});

  @override
  State<DetalheEstacaoScreen> createState() => _DetalheEstacaoScreenState();
}

class _DetalheEstacaoScreenState extends State<DetalheEstacaoScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<HistoricoPonto> _historico = [];
  bool _carregandoHistorico = false;
  String _intervalo = 'HOUR_1';
  int _dias = 1;
  double? _chuva72hReal;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _carregarHistorico();
    _carregarChuva72h();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _carregarChuva72h() async {
    if (!widget.estacao.temChuva) return;
    final mm72 = await context
        .read<EstacaoService>()
        .buscarChuva72h(widget.estacao.codigo);
    if (mounted) {
      setState(() => _chuva72hReal = mm72);
    }
  }

  Future<void> _carregarHistorico() async {
    setState(() => _carregandoHistorico = true);
    final agora = DateTime.now();
    final inicio = agora.subtract(Duration(days: _dias));
    final resultado = await context.read<EstacaoService>().buscarHistorico(
          codigoEstacao: widget.estacao.codigo,
          inicio: inicio,
          fim: agora,
          intervalo: _intervalo,
        );
    if (mounted) {
      setState(() {
        _historico = resultado;
        _carregandoHistorico = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.estacao;
    final nivel = e.calcularNivelGeral(mm72Override: _chuva72hReal);

    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            expandedHeight: 190,
            pinned: true,
            actions: [
              Consumer<FavoritosService>(
                builder: (_, favs, __) => IconButton(
                  tooltip: 'Favoritar estação',
                  icon: Icon(
                    favs.eFavorito(e.codigo) ? Icons.star : Icons.star_outline,
                    color: favs.eFavorito(e.codigo)
                        ? AppTheme.laranja
                        : Colors.white70,
                  ),
                  onPressed: () => favs.alternarFavorito(e.codigo),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppTheme.azulMarinho, nivel.cor.withOpacity(0.75)],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 52, 20, 48),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '${e.codigo} · ${e.tipo.label}',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          e.nome,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          [e.regiao, e.bacia]
                              .where((s) => s.isNotEmpty)
                              .join(' · '),
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: nivel.cor,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(nivel.icone,
                                      color: Colors.white, size: 14),
                                  const SizedBox(width: 4),
                                  Text(
                                    nivel.label,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            if (e.ultimaLeitura != null)
                              Text(
                                DateFormat('dd/MM HH:mm')
                                    .format(e.ultimaLeitura!),
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            bottom: TabBar(
              controller: _tabCtrl,
              indicatorColor: AppTheme.laranja,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              tabs: const [
                Tab(text: 'Dados atuais'),
                Tab(text: 'Histórico'),
                Tab(text: 'Risco'),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            _TabDadosAtuais(estacao: e, chuva72h: _chuva72hReal),
            _TabHistorico(
              historico: _historico,
              carregando: _carregandoHistorico,
              intervalo: _intervalo,
              dias: _dias,
              onMudarIntervalo: (v) {
                setState(() => _intervalo = v);
                _carregarHistorico();
              },
              onMudarDias: (v) {
                setState(() => _dias = v);
                _carregarHistorico();
              },
              estacao: e,
            ),
            _TabRisco(estacao: e, chuva72h: _chuva72hReal),
          ],
        ),
      ),
    );
  }
}

class _TabDadosAtuais extends StatelessWidget {
  final Estacao estacao;
  final double? chuva72h;
  const _TabDadosAtuais({required this.estacao, this.chuva72h});

  @override
  Widget build(BuildContext context) {
    final e = estacao;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (e.emManutencao)
          const _AvisoBox(
            cor: AppTheme.corManutencao,
            icone: Icons.build_circle_outlined,
            texto: 'Esta estação está sinalizada em manutenção.',
          ),
        if (e.dadosAtrasados && !e.emManutencao)
          const _AvisoBox(
            cor: AppTheme.corAlerta,
            icone: Icons.schedule,
            texto:
                'Última leitura há mais de 20 minutos. Dados podem estar atrasados ou ausentes.',
          ),
        if (e.possuiDadoNaoHomologado)
          const _AvisoBox(
            cor: AppTheme.corAtencao,
            icone: Icons.info_outline,
            texto:
                'Um ou mais sensores desta estação possuem dado não homologado pela Defesa Civil RS.',
          ),
        if (e.temRio) ...[
          _SecaoTitulo('Rio${e.nomeRio != null ? ' — ${e.nomeRio}' : ''}'),
          _CardMetrica([
            _Metrica('Nível atual',
                e.nivelRio != null ? '${e.nivelRio!.toStringAsFixed(2)} m' : '—'),
            _Metrica('Tendência (1h)', _tendencia(e.tendenciaNivel, 'm')),
            _Metrica('Situação inundação', e.statusInundacaoDescricao),
            _Metrica(
              'Sensor homologado',
              e.dadoRioValido == true
                  ? 'Sim'
                  : (e.dadoRioValido == false ? 'Não' : '—'),
            ),
          ]),
        ],
        if (e.temChuva) ...[
          const _SecaoTitulo('Chuva acumulada'),
          _CardMetrica([
            _Metrica('5 min', _mm(e.chuva5min)),
            _Metrica('1 hora', _mm(e.chuva1h)),
            _Metrica('3 horas', _mm(e.chuva3h)),
            _Metrica('6 horas', _mm(e.chuva6h)),
            _Metrica('12 horas', _mm(e.chuva12h)),
            _Metrica('24 horas', _mm(e.chuva24h)),
            _Metrica('48 horas', _mm(e.chuva48h)),
            _Metrica('72 horas', _mm(chuva72h)),
            _Metrica('7 dias (168h)', _mm(e.chuva168h)),
            _Metrica(
              'Sensor homologado',
              e.dadoChuvaValido == true
                  ? 'Sim'
                  : (e.dadoChuvaValido == false ? 'Não' : '—'),
            ),
          ]),
        ],
        if (e.temperatura != null || e.sensacaoTermica != null) ...[
          const _SecaoTitulo('Temperatura'),
          _CardMetrica([
            _Metrica('Atual',
                e.temperatura != null ? '${e.temperatura!.toStringAsFixed(1)} °C' : '—'),
            _Metrica('Sensação térmica',
                e.sensacaoTermica != null ? '${e.sensacaoTermica!.toStringAsFixed(1)} °C' : '—'),
            _Metrica('Máxima hoje',
                e.tempMaxHoje != null ? '${e.tempMaxHoje!.toStringAsFixed(1)} °C' : '—'),
            _Metrica('Mínima hoje',
                e.tempMinHoje != null ? '${e.tempMinHoje!.toStringAsFixed(1)} °C' : '—'),
          ]),
        ],
        if (e.umidade != null || e.pressaoAtmos != null) ...[
          const _SecaoTitulo('Umidade e Pressão'),
          _CardMetrica([
            _Metrica('Umidade rel.',
                e.umidade != null ? '${e.umidade!.toStringAsFixed(0)} %' : '—'),
            _Metrica('Pressão atm.',
                e.pressaoAtmos != null ? '${e.pressaoAtmos!.toStringAsFixed(1)} hPa' : '—'),
          ]),
        ],
        if (e.ventoVelocidadeMedia != null || e.radiacaoSolar != null) ...[
          const _SecaoTitulo('Vento e Radiação'),
          _CardMetrica([
            _Metrica(
              'Vento médio',
              e.ventoVelocidadeMedia != null
                  ? '${e.ventoVelocidadeMedia!.toStringAsFixed(1)} km/h'
                  : '—',
            ),
            _Metrica(
              'Rajada máx.',
              e.ventoVelocidadeMax != null
                  ? '${e.ventoVelocidadeMax!.toStringAsFixed(1)} km/h'
                  : '—',
            ),
            _Metrica(
              'Direção',
              e.ventoDirecao != null ? '${e.ventoDirecao!.toStringAsFixed(0)}°' : '—',
            ),
            _Metrica(
              'Radiação solar',
              e.radiacaoSolar != null
                  ? '${e.radiacaoSolar!.toStringAsFixed(0)} W/m²'
                  : '—',
            ),
          ]),
        ],
        const SizedBox(height: 20),
      ],
    );
  }

  String _mm(double? v) => v != null ? '${v.toStringAsFixed(1)} mm' : '—';

  String _tendencia(double? v, String un) {
    if (v == null) return '—';
    if (v > 0.02) return 'Subindo (+${v.toStringAsFixed(2)} $un)';
    if (v < -0.02) return 'Descendo (${v.toStringAsFixed(2)} $un)';
    return 'Estável';
  }
}

class _TabHistorico extends StatelessWidget {
  final List<HistoricoPonto> historico;
  final bool carregando;
  final String intervalo;
  final int dias;
  final void Function(String) onMudarIntervalo;
  final void Function(int) onMudarDias;
  final Estacao estacao;

  const _TabHistorico({
    required this.historico,
    required this.carregando,
    required this.intervalo,
    required this.dias,
    required this.onMudarIntervalo,
    required this.onMudarDias,
    required this.estacao,
  });

  @override
  Widget build(BuildContext context) {
    final erro = context.watch<EstacaoService>().erroHistorico;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                value: dias,
                decoration: const InputDecoration(labelText: 'Período'),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Últimas 24h')),
                  DropdownMenuItem(value: 3, child: Text('Últimos 3 dias')),
                  DropdownMenuItem(value: 7, child: Text('Últimos 7 dias')),
                  DropdownMenuItem(value: 15, child: Text('Últimos 15 dias')),
                  DropdownMenuItem(value: 30, child: Text('Últimos 30 dias')),
                ],
                onChanged: (v) {
                  if (v != null) onMudarDias(v);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: intervalo,
                decoration: const InputDecoration(labelText: 'Agrupamento'),
                items: const [
                  DropdownMenuItem(value: 'MIN_10', child: Text('10 minutos')),
                  DropdownMenuItem(value: 'HOUR_1', child: Text('1 hora')),
                  DropdownMenuItem(value: 'HOUR_3', child: Text('3 horas')),
                  DropdownMenuItem(value: 'HOUR_6', child: Text('6 horas')),
                  DropdownMenuItem(value: 'HOUR_12', child: Text('12 horas')),
                ],
                onChanged: (v) {
                  if (v != null) onMudarIntervalo(v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (carregando)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(),
            ),
          )
        else if (erro != null)
          _AvisoBox(cor: AppTheme.corEmergencia, icone: Icons.error_outline, texto: erro)
        else if (historico.isEmpty)
          const _AvisoBox(
            cor: Colors.grey,
            icone: Icons.timeline,
            texto: 'Sem registros históricos disponíveis para o período selecionado.',
          )
        else
          GraficoHistoricoWidget(historico: historico, estacao: estacao),
      ],
    );
  }
}

class _TabRisco extends StatelessWidget {
  final Estacao estacao;
  final double? chuva72h;
  const _TabRisco({required this.estacao, this.chuva72h});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        IndicadorRiscoWidget(estacao: estacao, chuva72h: chuva72h),
        const SizedBox(height: 14),
        // Tabela de limiares de chuva (HM-06)
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8),
            ],
          ),
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16, 2, 16, 8),
                child: Text(
                  'Limiares de chuva acumulada',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
              _LinhaLimiar('Normal', 'Nenhuma condição atingida', AppTheme.corNormal),
              _LinhaLimiar('Atenção', 'mm24 ≥ 30 ou mm48 ≥ 50 ou mm72 ≥ 60', AppTheme.corAtencao),
              _LinhaLimiar('Alerta', 'mm24 ≥ 50 ou mm48 ≥ 70 ou mm72 ≥ 90', AppTheme.corAlerta),
              _LinhaLimiar('Emergência', 'mm24 ≥ 80 ou mm48 ≥ 100 ou mm72 ≥ 120', AppTheme.corEmergencia),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('Testar notificação desta estação'),
            onPressed: () async {
              await NotificacaoService.mostrarNotificacaoTeste(
                context: context,
                estacao: estacao,
              );
              if (!kIsWeb && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notificação de teste disparada.'),
                  ),
                );
              }
            },
          ),
        ),
        const SizedBox(height: 12),
        const _AvisoBox(
          cor: AppTheme.laranja,
          icone: Icons.warning_amber_rounded,
          texto:
              'Indicadores de risco são meramente informativos e não substituem comunicados oficiais da Defesa Civil RS.',
        ),
      ],
    );
  }
}

class _LinhaLimiar extends StatelessWidget {
  final String nivel;
  final String condicao;
  final Color cor;
  const _LinhaLimiar(this.nivel, this.condicao, this.cor);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 84,
            child: Text(
              nivel,
              style: TextStyle(fontWeight: FontWeight.w700, color: cor, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              condicao,
              style: const TextStyle(fontSize: 12, color: Color(0xFF4D5870)),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvisoBox extends StatelessWidget {
  final Color cor;
  final IconData icone;
  final String texto;
  const _AvisoBox({required this.cor, required this.icone, required this.texto});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cor.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Icon(icone, color: cor, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }
}

class _SecaoTitulo extends StatelessWidget {
  final String texto;
  const _SecaoTitulo(this.texto);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Text(
        texto,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 15,
          color: AppTheme.azulMarinho,
        ),
      ),
    );
  }
}

class _CardMetrica extends StatelessWidget {
  final List<_Metrica> metricas;
  const _CardMetrica(this.metricas);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8),
        ],
      ),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        childAspectRatio: 2.6,
        padding: const EdgeInsets.all(12),
        children: metricas,
      ),
    );
  }
}

class _Metrica extends StatelessWidget {
  final String label;
  final String valor;
  const _Metrica(this.label, this.valor);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 11, color: Color(0xFF566477))),
          Text(
            valor,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppTheme.azulMarinho,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
