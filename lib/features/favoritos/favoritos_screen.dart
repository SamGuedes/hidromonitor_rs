import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/estacao.dart';
import '../../data/services/estacao_service.dart';
import '../../data/services/favoritos_service.dart';
import '../../data/services/notificacao_service.dart';
import '../estacoes/screens/detalhe_estacao_screen.dart';

class FavoritosScreen extends StatelessWidget {
  const FavoritosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      appBar: AppBar(
        title: const Text('Estações Favoritas'),
        actions: [
          IconButton(
            tooltip: 'Enviar notificação de teste',
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () async {
              await NotificacaoService.mostrarNotificacaoTeste(context: context);
              if (!kIsWeb && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notificação de teste disparada!'),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: Consumer2<FavoritosService, EstacaoService>(
        builder: (context, favs, estacaoSvc, _) {
          final favoritas = estacaoSvc.estacoes
              .where((e) => favs.eFavorito(e.codigo))
              .toList();

          if (favoritas.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.star_outline,
                        size: 64, color: Colors.grey),
                    const SizedBox(height: 14),
                    const Text(
                      'Nenhuma estação favorita',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Toque na estrela em qualquer estação para acompanhá-la aqui e receber alertas locais.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await NotificacaoService.mostrarNotificacaoTeste(context: context);
                        if (!kIsWeb && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Notificação de teste disparada!'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('Testar notificação local'),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 10),
            itemCount: favoritas.length,
            itemBuilder: (context, i) =>
                _CardFavorito(estacao: favoritas[i], favs: favs),
          );
        },
      ),
    );
  }
}

class _CardFavorito extends StatelessWidget {
  final Estacao estacao;
  final FavoritosService favs;
  const _CardFavorito({required this.estacao, required this.favs});

  @override
  Widget build(BuildContext context) {
    final e = estacao;
    final nivel = e.nivelGeral;

    return Dismissible(
      key: Key(e.codigo),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.red.shade100,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.red),
      ),
      onDismissed: (_) => favs.alternarFavorito(e.codigo),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => DetalheEstacaoScreen(estacao: e)),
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
                  child: Icon(e.tipo.icone, color: nivel.cor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.nome,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: AppTheme.azulMarinho,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${e.codigo} · ${e.regiao}',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF566477)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: [
                          if (e.nivelRio != null)
                            _Pill('${e.nivelRio!.toStringAsFixed(2)} m'),
                          if (e.chuva24h != null)
                            _Pill('${e.chuva24h!.toStringAsFixed(1)} mm'),
                          if (e.temperatura != null)
                            _Pill('${e.temperatura!.toStringAsFixed(1)}°C'),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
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
                    const SizedBox(height: 4),
                    const Icon(Icons.chevron_right,
                        color: Colors.grey, size: 20),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  const _Pill(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF3FA),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 10, color: AppTheme.azulMarinho),
      ),
    );
  }
}
