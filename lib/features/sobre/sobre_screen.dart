import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/notificacao_service.dart';

class SobreScreen extends StatelessWidget {
  const SobreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      appBar: AppBar(title: const Text('Sobre e Configurações')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.azulMarinho, Color(0xFF1A1660)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.laranja.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.water_drop,
                      color: AppTheme.laranja, size: 36),
                ),
                const SizedBox(height: 12),
                const Text(
                  'HidroMonitor RS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Monitoramento Hidrometeorológico · Versão 1.0.0',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Seção de Perfil / Autenticação JWT
          const _CardAutenticacao(),

          // Botão de teste de notificação (HM-07)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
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
                  'Notificações locais',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Requer permissão do dispositivo. Alertas locais monitoram suas estações favoritas '
                  'e dependem de serviço externo para disparo em segundo plano.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF4D5870)),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await NotificacaoService.mostrarNotificacaoTeste(
                        context: context,
                      );
                      if (!kIsWeb && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Notificação de teste enviada!'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.notifications_active_outlined, size: 18),
                    label: const Text('Enviar notificação de teste'),
                  ),
                ),
              ],
            ),
          ),

          const _Secao(
            titulo: 'Aviso legal e caráter não oficial',
            conteudo:
                'Os indicadores e alertas exibidos neste aplicativo têm caráter meramente indicativo '
                'e NÃO constituem previsão garantida de enchente nem substituem comunicados oficiais '
                'da Defesa Civil RS, Corpo de Bombeiros ou Prefeituras.\n\n'
                'Em caso de emergência, siga sempre as orientações oficiais das autoridades (ligue 199 ou 193).',
            destaque: true,
          ),
          const _Secao(
            titulo: 'Fonte de dados',
            conteudo:
                'Os dados são consumidos exclusivamente via HTTPS da API GraphQL pública da '
                'Rede Hidrometeorológica da Defesa Civil do Estado do Rio Grande do Sul:\n\n'
                '• Endpoint: redehidrometeorologica.defesacivil.rs.gov.br/graphql\n'
                '• Ciclo de atualização: a cada 5 minutos\n'
                '• Histórico disponível: últimos 3 meses',
          ),
          const _Secao(
            titulo: 'Limiares de chuva acumulada',
            conteudo:
                '• NORMAL: nenhuma condição atingida\n'
                '• ATENÇÃO: mm24 ≥ 30 ou mm48 ≥ 50 ou mm72 ≥ 60\n'
                '• ALERTA: mm24 ≥ 50 ou mm48 ≥ 70 ou mm72 ≥ 90\n'
                '• EMERGÊNCIA: mm24 ≥ 80 ou mm48 ≥ 100 ou mm72 ≥ 120\n\n'
                'O aplicativo exibe sempre o maior nível atingido entre chuva e nível do rio.',
          ),
          const _Secao(
            titulo: 'Limiares de nível do rio',
            conteudo:
                'Fornecidos diretamente pela API da Defesa Civil RS conforme as cotas cadastradas '
                'para cada estação: 0 (Normalidade), 1 (Atenção Inundação), 2 (Alerta Inundação) e '
                '3 (Inundação / Criticidade).',
          ),
          const _Secao(
            titulo: 'Dados ausentes ou em manutenção',
            conteudo:
                'Valores exibidos como "—" indicam ausência de leitura nos últimos 20 minutos. '
                'Estações com falha de sensor ou manutenção programada recebem aviso específico.',
          ),
          const SizedBox(height: 12),
          const Text(
            'Dados disponibilizados pela Defesa Civil do Estado do Rio Grande do Sul · Casa Militar',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.grey),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _CardAutenticacao extends StatelessWidget {
  const _CardAutenticacao();

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, auth, _) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8EEF7)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.verified_user_outlined,
                      color: AppTheme.azulMarinho, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Acesso e Autenticação (JWT)',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Perfil atual: ${auth.perfil.label}',
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppTheme.azulMarinho),
              ),
              if (auth.autenticado)
                Text(
                  'Usuário: ${auth.usuario ?? '-'} · Token JWT salvo com criptografia',
                  style: const TextStyle(fontSize: 12, color: AppTheme.corNormal),
                )
              else
                const Text(
                  'Usando acesso público. Configure um JWT para ambientes autenticados.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF4D5870)),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _abrirDialogJwt(context, auth),
                      child: Text(auth.autenticado
                          ? 'Alterar sessão JWT'
                          : 'Entrar com JWT'),
                    ),
                  ),
                  if (auth.autenticado) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => auth.sair(),
                      child: const Text('Sair'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _abrirDialogJwt(BuildContext context, AuthService auth) {
    final userCtrl = TextEditingController(text: auth.usuario ?? '');
    final tokenCtrl = TextEditingController();
    PerfilAcesso perfil = PerfilAcesso.operador;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Autenticação JWT'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: userCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Usuário ou e-mail',
                    hintText: 'ex: operador@defesacivil.rs.gov.br',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<PerfilAcesso>(
                  value: perfil,
                  decoration: const InputDecoration(labelText: 'Perfil'),
                  items: [PerfilAcesso.operador, PerfilAcesso.tecnico]
                      .map((p) =>
                          DropdownMenuItem(value: p, child: Text(p.label)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => perfil = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: tokenCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Token JWT (opcional para demo)',
                    hintText: 'eyJhbGci...',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                final usuario = userCtrl.text.trim().isEmpty
                    ? 'operador.demo'
                    : userCtrl.text.trim();
                final ok = await auth.entrarComJwt(
                  usuario: usuario,
                  perfil: perfil,
                  tokenExterno: tokenCtrl.text,
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok
                          ? 'Sessão JWT salva com segurança.'
                          : 'Formato de token JWT inválido.'),
                    ),
                  );
                }
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Secao extends StatelessWidget {
  final String titulo;
  final String conteudo;
  final bool destaque;
  const _Secao({
    required this.titulo,
    required this.conteudo,
    this.destaque = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: destaque ? const Color(0xFFFFF4E6) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: destaque
              ? AppTheme.laranja.withOpacity(0.45)
              : const Color(0xFFE8EEF7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 6),
          Text(
            conteudo,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: Color(0xFF4D5870),
            ),
          ),
        ],
      ),
    );
  }
}
