import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/estacao.dart';

class IndicadorRiscoWidget extends StatelessWidget {
  final Estacao estacao;
  final double? chuva72h;
  const IndicadorRiscoWidget({
    super.key,
    required this.estacao,
    this.chuva72h,
  });

  @override
  Widget build(BuildContext context) {
    final nivelRio = estacao.nivelRioAlerta;
    final nivelChuva = estacao.calcularRiscoChuva(mm72Override: chuva72h);
    final nivelGeral = estacao.calcularNivelGeral(mm72Override: chuva72h);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: nivelGeral.cor.withOpacity(0.45), width: 2),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(nivelGeral.icone, color: nivelGeral.cor, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Potencial risco de alagamento',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: nivelGeral.cor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        nivelGeral.label.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            estacao.descricaoRiscoAlagamento(mm72Override: chuva72h),
            style: const TextStyle(fontSize: 13, color: Color(0xFF4D5870)),
          ),
          const Divider(height: 24),
          _LinhaComponente(
            'Nível do rio (Defesa Civil RS)',
            estacao.temRio ? estacao.statusInundacaoDescricao : 'Sem sensor',
            estacao.temRio ? nivelRio.cor : Colors.grey,
          ),
          const SizedBox(height: 8),
          _LinhaComponente(
            'Chuva acumulada (24h/48h/72h)',
            estacao.temChuva ? nivelChuva.label : 'Sem sensor',
            estacao.temChuva ? nivelChuva.cor : Colors.grey,
          ),
          if (estacao.temChuva) ...[
            const SizedBox(height: 16),
            if (estacao.chuva24h != null)
              _BarraChuva('24h', estacao.chuva24h!, 80),
            if (estacao.chuva48h != null)
              _BarraChuva('48h', estacao.chuva48h!, 100),
            if (chuva72h != null) _BarraChuva('72h', chuva72h!, 120),
          ],
        ],
      ),
    );
  }
}

class _LinhaComponente extends StatelessWidget {
  final String label;
  final String status;
  final Color cor;
  const _LinhaComponente(this.label, this.status, this.cor);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFF4D5870)),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: cor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            status,
            style: TextStyle(
              color: cor,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}

class _BarraChuva extends StatelessWidget {
  final String label;
  final double valor;
  final double limiteEmergencia;
  const _BarraChuva(this.label, this.valor, this.limiteEmergencia);

  @override
  Widget build(BuildContext context) {
    final pct = (valor / limiteEmergencia).clamp(0.0, 1.0);
    final cor = pct >= 1.0
        ? AppTheme.corEmergencia
        : pct >= 0.625
            ? AppTheme.corAlerta
            : pct >= 0.375
                ? AppTheme.corAtencao
                : AppTheme.corNormal;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.azulMarinho,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: pct,
                backgroundColor: Colors.grey.shade200,
                color: cor,
                minHeight: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 62,
            child: Text(
              '${valor.toStringAsFixed(1)} mm',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12, color: Color(0xFF566477)),
            ),
          ),
        ],
      ),
    );
  }
}
