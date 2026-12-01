import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hidromonitor_rs/data/services/auth_service.dart';
import 'package:hidromonitor_rs/data/services/estacao_service.dart';
import 'package:hidromonitor_rs/data/services/favoritos_service.dart';
import 'package:hidromonitor_rs/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('navega entre abas e exibe dados simulados da API', (tester) async {
    final mockClient = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'data': {
            'tags_data': {
              'proximaAtualizacaoEm': '2026-11-29T15:20:00.000Z',
              'qualle_meteorologia': [
                {
                  'codigo': 'DCRS-00001',
                  'name': {'prefix': 'DCRS-00001', 'general': 'Igrejinha', 'local': ''},
                  'show': 'true',
                  'timestamp': DateTime.now().toIso8601String(),
                  'position': {
                    'bacia': 'RS - Sinos',
                    'latitude': -29.57,
                    'longitude': -50.79,
                    'regiao': 'Metropolitana',
                  },
                  'data': {
                    'rio': {
                      'rio_nivel': {'value': 27.1},
                      'rio_alarmes': {
                        'inundacao': {
                          'ativo': {'value': true},
                          'status': {'value': 1},
                        },
                      },
                    },
                    'chuva': {
                      'acumulado': {'h024': {'value': 35.0}},
                    },
                  },
                  'filter': {
                    'relacao': {
                      'tem_nivel_do_rio': true,
                      'tem_chuva_acumulada': true,
                    },
                  },
                },
              ],
            },
          },
        }),
        200,
      );
    });

    final estacaoSvc = EstacaoService(client: mockClient);
    final favsSvc = FavoritosService();
    final authSvc = AuthService();

    await tester.pumpWidget(HidroMonitorApp(
      estacaoService: estacaoSvc,
      favoritosService: favsSvc,
      authService: authSvc,
    ));
    await tester.pumpAndSettle();

    expect(find.text('HidroMonitor RS'), findsOneWidget);
    expect(find.text('Igrejinha'), findsWidgets);

    // Navega para aba Estações
    await tester.tap(find.text('Estações'));
    await tester.pumpAndSettle();
    expect(find.text('1 estações encontradas'), findsOneWidget);

    // Abre tela Sobre e verifica aviso não oficial (HM-10)
    await tester.tap(find.text('Início'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Aviso legal e caráter não oficial'),
      200,
    );
    expect(find.text('Aviso legal e caráter não oficial'), findsOneWidget);
  });

  testWidgets('exibe mensagem de erro quando API está indisponível (HM-09)', (tester) async {
    final mockClient = MockClient((_) async => http.Response('Erro', 503));
    final estacaoSvc = EstacaoService(client: mockClient);

    await tester.pumpWidget(HidroMonitorApp(
      estacaoService: estacaoSvc,
      favoritosService: FavoritosService(),
      authService: AuthService(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Serviço indisponível'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });

  testWidgets('simulador de cenário reage aos botões de risco', (tester) async {
    final mockClient = MockClient((_) async => http.Response(
          jsonEncode({
            'data': {
              'tags_data': {
                'qualle_meteorologia': [
                  {
                    'codigo': 'DCRS-00001',
                    'name': {'general': 'Igrejinha'},
                    'show': 'true',
                    'timestamp': DateTime.now().toIso8601String(),
                    'position': {'bacia': 'RS - Sinos', 'regiao': 'Metropolitana'},
                    'data': {},
                    'filter': {'relacao': {}},
                  },
                ],
              },
            },
          }),
          200,
        ));

    await tester.pumpWidget(HidroMonitorApp(
      estacaoService: EstacaoService(client: mockClient),
      favoritosService: FavoritosService(),
      authService: AuthService(),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simulador de Cenário de Risco'));
    await tester.pumpAndSettle();
    expect(find.text('Simulador de Cenário'), findsOneWidget);

    await tester.tap(find.text('Emergência Crítica'));
    await tester.pumpAndSettle();
    expect(find.text('EMERGÊNCIA'), findsOneWidget);
  });
}
