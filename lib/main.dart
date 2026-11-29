import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/services/auth_service.dart';
import 'data/services/estacao_service.dart';
import 'data/services/favoritos_service.dart';
import 'data/services/notificacao_service.dart';
import 'features/home/screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  await NotificacaoService.inicializar();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  runApp(const HidroMonitorApp());
}

class HidroMonitorApp extends StatelessWidget {
  final EstacaoService? estacaoService;
  final FavoritosService? favoritosService;
  final AuthService? authService;

  const HidroMonitorApp({
    super.key,
    this.estacaoService,
    this.favoritosService,
    this.authService,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>(
          create: (_) => authService ?? (AuthService()..carregarSessao()),
        ),
        ChangeNotifierProvider<FavoritosService>(
          create: (_) => favoritosService ?? FavoritosService(),
        ),
        ChangeNotifierProxyProvider<AuthService, EstacaoService>(
          create: (_) => estacaoService ?? EstacaoService(),
          update: (_, auth, service) {
            final s = service ?? EstacaoService();
            s.vincularAuth(auth);
            return s;
          },
        ),
      ],
      child: MaterialApp(
        title: 'HidroMonitor RS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.tema,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const HomeScreen(),
        builder: (context, child) {
          return LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth <= 520) return child!;
              return Container(
                color: const Color(0xFF0A0D2E),
                alignment: Alignment.center,
                child: Container(
                  width: 412,
                  height: (constraints.maxHeight - 24).clamp(600, 880),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black54,
                        blurRadius: 32,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  child: child,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
