import 'package:flutter_test/flutter_test.dart';
import 'package:hidromonitor_rs/data/models/estacao.dart';
import 'package:hidromonitor_rs/data/services/auth_service.dart';

void main() {
  group('Estacao.fromJson (payload real da API Defesa Civil RS)', () {
    test('interpreta corretamente show como string, status int e crepdec int', () {
      final json = {
        'codigo': 'DCRS-00001',
        'name': {'prefix': 'DCRS-00001', 'general': 'Igrejinha', 'local': ''},
        'show': 'true',
        'timestamp': '2026-11-29T12:10:00.000',
        'position': {
          'bacia': 'RS - Sinos',
          'latitude': -29.5743,
          'longitude': -50.7961,
          'regiao': 'Metropolitana de Porto Alegre',
          'altitude': null,
          'filtros': {
            'outros': {
              'crepdec': {
                'nome': {'value': 'METROPOLITANA'},
                'codigo': {'value': 1},
              },
            },
          },
        },
        'data': {
          'rio': {
            'rio_alarmes': {
              'inundacao': {
                'ativo': {'value': true},
                'status': {'value': 2},
              },
            },
            'rio_nome': null,
            'rio_nivel': {'value': 27.17},
            'rio_nivel_tendencia': {'value': 0.15},
            'homologacao': {
              'relacao': {'valido': {'value': true}},
            },
          },
          'chuva': {
            'acumulado': {
              'h024': {'value': 12.5},
              'h048': {'value': 20.0},
            },
          },
        },
        'filter': {
          'relacao': {
            'tem_chuva_acumulada': true,
            'tem_nivel_do_rio': true,
          },
        },
        'resource': {
          'estacao': {
            'estado': {
              'manutencao': {'value': false},
            },
          },
        },
      };

      final e = Estacao.fromJson(json);

      expect(e.codigo, 'DCRS-00001');
      expect(e.nome, 'Igrejinha');
      expect(e.visivel, true);
      expect(e.crepdecCodigo, '1');
      expect(e.nivelRio, 27.17);
      expect(e.nivelRioAlerta, NivelAlerta.alerta);
      expect(e.statusInundacaoDescricao, 'Alerta Inundação');
      expect(e.nivelGeral, NivelAlerta.alerta);
    });
  });

  group('Limiares de risco por chuva acumulada (HM-06 / HM-08)', () {
    Estacao criarEstacao({double? mm24, double? mm48, double? mm72, int? statusRio}) {
      return Estacao(
        codigo: 'TEST-01',
        nome: 'Estação Teste',
        local: 'Centro',
        regiao: 'Metropolitana',
        bacia: 'Guaíba',
        temChuva: true,
        temRio: statusRio != null,
        inundacaoAtiva: statusRio != null,
        statusInundacaoCodigo: statusRio,
        chuva24h: mm24,
        chuva48h: mm48,
        chuva72h: mm72,
      );
    }

    test('NORMAL quando nenhuma condição é atingida', () {
      final e = criarEstacao(mm24: 29.9, mm48: 49.9, mm72: 59.9);
      expect(e.nivelRiscoChuva, NivelAlerta.normal);
    });

    test('ATENÇÃO quando mm24 >= 30 ou mm48 >= 50 ou mm72 >= 60', () {
      expect(criarEstacao(mm24: 30, mm48: 0, mm72: 0).nivelRiscoChuva, NivelAlerta.atencao);
      expect(criarEstacao(mm24: 0, mm48: 50, mm72: 0).nivelRiscoChuva, NivelAlerta.atencao);
      expect(criarEstacao(mm24: 0, mm48: 0, mm72: 60).nivelRiscoChuva, NivelAlerta.atencao);
    });

    test('ALERTA quando mm24 >= 50 ou mm48 >= 70 ou mm72 >= 90', () {
      expect(criarEstacao(mm24: 50, mm48: 0, mm72: 0).nivelRiscoChuva, NivelAlerta.alerta);
      expect(criarEstacao(mm24: 0, mm48: 70, mm72: 0).nivelRiscoChuva, NivelAlerta.alerta);
      expect(criarEstacao(mm24: 0, mm48: 0, mm72: 90).nivelRiscoChuva, NivelAlerta.alerta);
    });

    test('EMERGÊNCIA quando mm24 >= 80 ou mm48 >= 100 ou mm72 >= 120', () {
      expect(criarEstacao(mm24: 80, mm48: 0, mm72: 0).nivelRiscoChuva, NivelAlerta.emergencia);
      expect(criarEstacao(mm24: 0, mm48: 100, mm72: 0).nivelRiscoChuva, NivelAlerta.emergencia);
      expect(criarEstacao(mm24: 0, mm48: 0, mm72: 120).nivelRiscoChuva, NivelAlerta.emergencia);
    });

    test('retorna sempre o maior nível entre rio e chuva', () {
      final e = criarEstacao(mm24: 10, mm48: 15, mm72: 20, statusRio: 3);
      expect(e.nivelRiscoChuva, NivelAlerta.normal);
      expect(e.nivelRioAlerta, NivelAlerta.emergencia);
      expect(e.nivelGeral, NivelAlerta.emergencia);
    });
  });

  group('Autenticação JWT (AuthService)', () {
    test('valida formato estrutural de JWT', () {
      expect(AuthService.validarFormatoJwt('aaa.bbb.ccc'), true);
      expect(AuthService.validarFormatoJwt('token-invalido'), false);
      expect(AuthService.validarFormatoJwt('a.b'), false);
    });
  });
}
