import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../data/services/estacao_service.dart';

class StatusBarWidget extends StatelessWidget {
  final EstacaoService service;
  const StatusBarWidget({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    if (service.estaCarregando && service.ultimaAtualizacao == null) {
      return const Text(
        'Atualizando estações...',
        style: TextStyle(color: Colors.white70, fontSize: 12),
      );
    }

    if (service.ultimaAtualizacao == null) {
      return const Text(
        'Aguardando sincronização',
        style: TextStyle(color: Colors.white70, fontSize: 12),
      );
    }

    final fmt = DateFormat('dd/MM HH:mm');
    final atrasadas = service.totalAtrasadas;

    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: service.estado == EstadoCarregamento.erro
                ? AppTheme.corEmergencia
                : AppTheme.corNormal,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Atualizado ${fmt.format(service.ultimaAtualizacao!)}'
            '${atrasadas > 0 ? ' · $atrasadas com atraso' : ''}',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
