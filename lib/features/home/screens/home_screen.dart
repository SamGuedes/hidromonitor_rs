import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/estacao.dart';
import '../../../data/services/estacao_service.dart';
import '../../../data/services/favoritos_service.dart';
import '../../../shared/widgets/loading_shimmer.dart';
import '../../../shared/widgets/status_bar_widget.dart';
import '../../estacoes/screens/detalhe_estacao_screen.dart';
import '../../estacoes/screens/lista_estacoes_screen.dart';
import '../../favoritos/favoritos_screen.dart';
import '../../mapa/screens/mapa_screen.dart';
import '../../simulador/simulador_risco_screen.dart';
import '../../sobre/sobre_screen.dart';
import '../widgets/resumo_alertas_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _aba = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final favs = context.read<FavoritosService>();
      final service = context.read<EstacaoService>();
      await favs.carregar();
      await service.carregarEstacoes(favoritosParaNotificar: favs.favoritos);
      service.iniciarAutoRefresh(obterFavoritos: () => favs.favoritos);
    });
  }

  @override
  Widget build(BuildContext context) {
    const telas = [
      _HomeBody(),
      ListaEstacoesScreen(),
      MapaScreen(),
      FavoritosScreen(),
    ];

    return Scaffold(
      body: telas[_aba],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _aba,
        onDestinationSelected: (i) => setState(() => _aba = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt),
            label: 'Estações',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Mapa',
          ),
          NavigationDestination(
            icon: Icon(Icons.star_outline),
            selectedIcon: Icon(Icons.star),
            label: 'Favoritos',
          ),
        ],
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Consumer2<EstacaoService, FavoritosService>(
        builder: (context, service, favs, _) {
          return RefreshIndicator(
            onRefresh: () => service.carregarEstacoes(
              favoritosParaNotificar: favs.favoritos,
            ),
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: 150,
                  pinned: true,
                  flexibleSpace: FlexibleSpaceBar(
                    background: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppTheme.azulMarinho, Color(0xFF1A1660)],
                        ),
                      ),
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppTheme.laranja.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                      Icons.water_drop,
                                      color: AppTheme.laranja,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'HidroMonitor RS',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 19,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          'Defesa Civil do Rio Grande do Sul',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Informações e Configurações',
                                    icon: const Icon(Icons.info_outline,
                                        color: Colors.white70),
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const SobreScreen(),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Atualizar',
                                    icon: const Icon(Icons.refresh,
                                        color: Colors.white70),
                                    onPressed: () => service.carregarEstacoes(
                                      favoritosParaNotificar: favs.favoritos,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              StatusBarWidget(service: service),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                if (service.estaCarregando && service.estacoes.isEmpty)
                  const SliverToBoxAdapter(child: LoadingShimmer()),

                if (service.estado == EstadoCarregamento.erro)
                  SliverToBoxAdapter(
                    child: _ErroBanner(
                      mensagem: service.mensagemErro ?? 'Serviço indisponível.',
                    ),
                  ),

                if (service.estacoes.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: ResumoAlertasWidget(resumo: service.resumoAlertas),
                  ),
                  const SliverToBoxAdapter(child: _CardAtalhoSimulador()),
                  const SliverToBoxAdapter(
                    child: _SecaoTitulo('Estações em Atenção / Alerta'),
                  ),
                  _ListaAlertas(estacoes: service.estacoes),
                  const SliverToBoxAdapter(
                    child: _SecaoTitulo('Minhas Favoritas'),
                  ),
                  _ListaFavoritas(estacoes: service.estacoes, favs: favs),
                  const SliverToBoxAdapter(child: _AvisoNaoOficial()),
                  const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SecaoTitulo extends StatelessWidget {
  final String titulo;
  const _SecaoTitulo(this.titulo);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Text(
        titulo,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppTheme.azulMarinho,
        ),
      ),
    );
  }
}

class _ListaAlertas extends StatelessWidget {
  final List<Estacao> estacoes;
  const _ListaAlertas({required this.estacoes});

  @override
  Widget build(BuildContext context) {
    final alertas = estacoes
        .where((e) =>
            e.nivelGeral == NivelAlerta.emergencia ||
            e.nivelGeral == NivelAlerta.alerta ||
            e.nivelGeral == NivelAlerta.atencao)
        .take(10)
        .toList();

    if (alertas.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.corNormal.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.corNormal.withOpacity(0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.check_circle_outline, color: AppTheme.corNormal),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Todas as estações ativas estão em condição de normalidade.',
                    style: TextStyle(color: AppTheme.corNormal, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, i) => _CardResumoEstacao(estacao: alertas[i]),
        childCount: alertas.length,
      ),
    );
  }
}

class _ListaFavoritas extends StatelessWidget {
  final List<Estacao> estacoes;
  final FavoritosService favs;
  const _ListaFavoritas({required this.estacoes, required this.favs});

  @override
  Widget build(BuildContext context) {
    final favoritas =
        estacoes.where((e) => favs.eFavorito(e.codigo)).toList();

    if (favoritas.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE1E8F2)),
            ),
            child: const Row(
              children: [
                Icon(Icons.star_outline, color: AppTheme.laranja),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Toque na estrela na aba Estações para acompanhar seus locais favoritos aqui.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF4D5870)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, i) => _CardResumoEstacao(estacao: favoritas[i]),
        childCount: favoritas.length,
      ),
    );
  }
}

class _CardResumoEstacao extends StatelessWidget {
  final Estacao estacao;
  const _CardResumoEstacao({required this.estacao});

  @override
  Widget build(BuildContext context) {
    final nivel = estacao.nivelGeral;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetalheEstacaoScreen(estacao: estacao),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: nivel.cor.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(nivel.icone, color: nivel.cor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      estacao.nome,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: AppTheme.azulMarinho,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      estacao.bacia.isNotEmpty ? estacao.bacia : estacao.regiao,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF566477)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (estacao.nivelRio != null)
                      Text(
                        'Rio: ${estacao.nivelRio!.toStringAsFixed(2)} m',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.azulMarinho,
                        ),
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: nivel.cor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      nivel.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (estacao.chuva24h != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${estacao.chuva24h!.toStringAsFixed(1)} mm/24h',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ],
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardAtalhoSimulador extends StatelessWidget {
  const _CardAtalhoSimulador();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Material(
        color: AppTheme.azulMarinho,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SimuladorRiscoScreen()),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.laranja.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.tune_rounded,
                    color: AppTheme.laranja,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Simulador de Cenário de Risco',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'Teste limiares de chuva e rio em tempo real',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios,
                    color: Colors.white70, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AvisoNaoOficial extends StatelessWidget {
  const _AvisoNaoOficial();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4E6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.laranja.withOpacity(0.35)),
        ),
        child: const Row(
          children: [
            Icon(Icons.campaign_outlined, color: AppTheme.laranja, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Alertas indicativos — não substituem comunicados oficiais da Defesa Civil RS.',
                style: TextStyle(fontSize: 12, color: Color(0xFF6D3905)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErroBanner extends StatelessWidget {
  final String mensagem;
  const _ErroBanner({required this.mensagem});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.wifi_off, color: Colors.red),
                SizedBox(width: 8),
                Text(
                  'Serviço indisponível',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(mensagem, style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => context.read<EstacaoService>().carregarEstacoes(),
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}
