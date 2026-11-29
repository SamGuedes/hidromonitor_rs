import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/estacao.dart';
import '../../../data/services/estacao_service.dart';
import '../../../data/services/favoritos_service.dart';
import '../../../shared/widgets/loading_shimmer.dart';
import 'detalhe_estacao_screen.dart';

class ListaEstacoesScreen extends StatefulWidget {
  const ListaEstacoesScreen({super.key});

  @override
  State<ListaEstacoesScreen> createState() => _ListaEstacoesScreenState();
}

class _ListaEstacoesScreenState extends State<ListaEstacoesScreen> {
  final _buscaCtrl = TextEditingController();
  String _busca = '';
  TipoEstacao? _tipoFiltro;
  NivelAlerta? _alertaFiltro;
  String? _regiaoFiltro;
  String? _municipioFiltro;

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final temFiltros = _tipoFiltro != null ||
        _alertaFiltro != null ||
        _regiaoFiltro != null ||
        _municipioFiltro != null;

    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      appBar: AppBar(
        title: const Text('Estações'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              controller: _buscaCtrl,
              onChanged: (v) => setState(() => _busca = v),
              decoration: InputDecoration(
                hintText: 'Buscar por cidade, bacia ou código...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _busca.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _buscaCtrl.clear();
                          setState(() => _busca = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Filtros',
            icon: Badge(
              isLabelVisible: temFiltros,
              child: const Icon(Icons.filter_list),
            ),
            onPressed: () => _abrirFiltros(context),
          ),
        ],
      ),
      body: Consumer<EstacaoService>(
        builder: (context, service, _) {
          if (service.estaCarregando && service.estacoes.isEmpty) {
            return const LoadingShimmer();
          }

          if (service.estado == EstadoCarregamento.erro &&
              service.estacoes.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text(
                      service.mensagemErro ?? 'Erro ao carregar estações.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => service.carregarEstacoes(),
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ),
            );
          }

          final lista = service.filtrar(
            busca: _busca,
            tipo: _tipoFiltro,
            alerta: _alertaFiltro,
            regiao: _regiaoFiltro,
            municipio: _municipioFiltro,
          );

          return RefreshIndicator(
            onRefresh: () => service.carregarEstacoes(),
            child: Column(
              children: [
                if (temFiltros)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          if (_tipoFiltro != null)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Chip(label: Text(_tipoFiltro!.label)),
                            ),
                          if (_alertaFiltro != null)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Chip(label: Text(_alertaFiltro!.label)),
                            ),
                          if (_regiaoFiltro != null)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Chip(label: Text(_regiaoFiltro!)),
                            ),
                          if (_municipioFiltro != null)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Chip(label: Text(_municipioFiltro!)),
                            ),
                          TextButton(
                            onPressed: () => setState(() {
                              _tipoFiltro = null;
                              _alertaFiltro = null;
                              _regiaoFiltro = null;
                              _municipioFiltro = null;
                            }),
                            child: const Text('Limpar'),
                          ),
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  child: Row(
                    children: [
                      Text(
                        '${lista.length} estações encontradas',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF566477)),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: lista.isEmpty
                      ? const Center(
                          child: Text(
                            'Nenhuma estação encontrada com os filtros atuais.',
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          itemCount: lista.length,
                          itemBuilder: (context, i) =>
                              _CardEstacao(estacao: lista[i]),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _abrirFiltros(BuildContext context) {
    final service = context.read<EstacaoService>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _PainelFiltros(
        tipoAtual: _tipoFiltro,
        alertaAtual: _alertaFiltro,
        regiaoAtual: _regiaoFiltro,
        municipioAtual: _municipioFiltro,
        regioes: service.regioesDisponiveis,
        municipios: service.municipiosDisponiveis,
        onAplicar: (tipo, alerta, regiao, mun) {
          setState(() {
            _tipoFiltro = tipo;
            _alertaFiltro = alerta;
            _regiaoFiltro = regiao;
            _municipioFiltro = mun;
          });
        },
      ),
    );
  }
}

class _CardEstacao extends StatelessWidget {
  final Estacao estacao;
  const _CardEstacao({required this.estacao});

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
                  color: nivel.cor.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(estacao.tipo.icone, color: nivel.cor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            estacao.nome,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: AppTheme.azulMarinho,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (estacao.dadosAtrasados)
                          const Tooltip(
                            message: 'Leitura atrasada (> 20 min)',
                            child: Icon(Icons.schedule,
                                size: 15, color: Colors.orange),
                          ),
                      ],
                    ),
                    Text(
                      '${estacao.codigo} · ${estacao.regiao.isNotEmpty ? estacao.regiao : estacao.tipo.label}',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF566477)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (estacao.nivelRio != null)
                          _Pill('${estacao.nivelRio!.toStringAsFixed(2)} m',
                              Icons.water),
                        if (estacao.chuva24h != null)
                          _Pill('${estacao.chuva24h!.toStringAsFixed(1)} mm',
                              Icons.grain),
                        if (estacao.temperatura != null)
                          _Pill(
                              '${estacao.temperatura!.toStringAsFixed(1)}°C',
                              Icons.thermostat),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                  const SizedBox(height: 6),
                  Consumer<FavoritosService>(
                    builder: (_, favs, __) => GestureDetector(
                      onTap: () => favs.alternarFavorito(estacao.codigo),
                      child: Icon(
                        favs.eFavorito(estacao.codigo)
                            ? Icons.star
                            : Icons.star_outline,
                        color: favs.eFavorito(estacao.codigo)
                            ? AppTheme.laranja
                            : Colors.grey,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final IconData icon;
  const _Pill(this.label, this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF3FA),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: AppTheme.azulMarinho),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: AppTheme.azulMarinho),
          ),
        ],
      ),
    );
  }
}

class _PainelFiltros extends StatefulWidget {
  final TipoEstacao? tipoAtual;
  final NivelAlerta? alertaAtual;
  final String? regiaoAtual;
  final String? municipioAtual;
  final List<String> regioes;
  final List<String> municipios;
  final void Function(TipoEstacao?, NivelAlerta?, String?, String?) onAplicar;

  const _PainelFiltros({
    this.tipoAtual,
    this.alertaAtual,
    this.regiaoAtual,
    this.municipioAtual,
    required this.regioes,
    required this.municipios,
    required this.onAplicar,
  });

  @override
  State<_PainelFiltros> createState() => _PainelFiltrosState();
}

class _PainelFiltrosState extends State<_PainelFiltros> {
  TipoEstacao? _tipo;
  NivelAlerta? _alerta;
  String? _regiao;
  String? _municipio;

  @override
  void initState() {
    super.initState();
    _tipo = widget.tipoAtual;
    _alerta = widget.alertaAtual;
    _regiao = widget.regiaoAtual;
    _municipio = widget.municipioAtual;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Filtros',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() {
                    _tipo = null;
                    _alerta = null;
                    _regiao = null;
                    _municipio = null;
                  }),
                  child: const Text('Limpar tudo'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text('Tipo de estação',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: TipoEstacao.values
                  .map((t) => ChoiceChip(
                        label: Text(t.label),
                        selected: _tipo == t,
                        onSelected: (v) => setState(() => _tipo = v ? t : null),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            const Text('Nível de alerta',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                NivelAlerta.normal,
                NivelAlerta.atencao,
                NivelAlerta.alerta,
                NivelAlerta.emergencia,
              ]
                  .map((a) => ChoiceChip(
                        label: Text(a.label),
                        selected: _alerta == a,
                        selectedColor: a.cor.withOpacity(0.2),
                        onSelected: (v) =>
                            setState(() => _alerta = v ? a : null),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            const Text('Região',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _regiao,
              isExpanded: true,
              hint: const Text('Todas as regiões'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Todas')),
                ...widget.regioes
                    .map((r) => DropdownMenuItem(value: r, child: Text(r))),
              ],
              onChanged: (v) => setState(() => _regiao = v),
            ),
            const SizedBox(height: 12),
            const Text('Município / Estação',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _municipio,
              isExpanded: true,
              hint: const Text('Todos os municípios'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Todos')),
                ...widget.municipios
                    .map((m) => DropdownMenuItem(value: m, child: Text(m))),
              ],
              onChanged: (v) => setState(() => _municipio = v),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  widget.onAplicar(_tipo, _alerta, _regiao, _municipio);
                  Navigator.pop(context);
                },
                child: const Text('Aplicar filtros'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
