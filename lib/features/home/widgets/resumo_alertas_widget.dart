import 'package:flutter/material.dart';
import '../../../data/models/estacao.dart';

class ResumoAlertasWidget extends StatelessWidget {
  final Map<NivelAlerta, int> resumo;
  const ResumoAlertasWidget({super.key, required this.resumo});

  @override
  Widget build(BuildContext context) {
    final total = resumo.values.fold(0, (a, b) => a + b);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              '$total estações monitoradas',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Row(
            children: [
              _Chip(nivel: NivelAlerta.emergencia, count: resumo[NivelAlerta.emergencia] ?? 0),
              const SizedBox(width: 8),
              _Chip(nivel: NivelAlerta.alerta, count: resumo[NivelAlerta.alerta] ?? 0),
              const SizedBox(width: 8),
              _Chip(nivel: NivelAlerta.atencao, count: resumo[NivelAlerta.atencao] ?? 0),
              const SizedBox(width: 8),
              _Chip(nivel: NivelAlerta.normal, count: resumo[NivelAlerta.normal] ?? 0),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final NivelAlerta nivel;
  final int count;
  const _Chip({required this.nivel, required this.count});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: nivel.cor.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: nivel.cor.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 20,
                color: nivel.cor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              nivel.label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: nivel.cor,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
