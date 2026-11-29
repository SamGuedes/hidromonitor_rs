import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum PerfilAcesso { publico, operador, tecnico }

extension PerfilAcessoExt on PerfilAcesso {
  String get label {
    switch (this) {
      case PerfilAcesso.publico:
        return 'Cidadão (Consulta Pública)';
      case PerfilAcesso.operador:
        return 'Operador Defesa Civil';
      case PerfilAcesso.tecnico:
        return 'Técnico / Homologação';
    }
  }

  String get descricao {
    switch (this) {
      case PerfilAcesso.publico:
        return 'Acesso aberto à Rede Hidrometeorológica pública da Defesa Civil RS.';
      case PerfilAcesso.operador:
        return 'Perfil autenticado via JWT para monitoramento operacional e alertas.';
      case PerfilAcesso.tecnico:
        return 'Perfil autenticado via JWT com diagnóstico técnico e testes de homologação.';
    }
  }
}

/// Serviço de autenticação JWT com armazenamento criptografado (FlutterSecureStorage).
/// A API pública da Defesa Civil RS funciona sem token, mas o app está preparado
/// para enviar cabeçalho `Authorization: Bearer <JWT>` quando autenticado em homologação.
class AuthService extends ChangeNotifier {
  static const _keyToken = 'hidromonitor_jwt_token';
  static const _keyUsuario = 'hidromonitor_usuario';
  static const _keyPerfil = 'hidromonitor_perfil';

  final FlutterSecureStorage _storage;

  String? _jwtToken;
  String? _usuario;
  PerfilAcesso _perfil = PerfilAcesso.publico;
  bool _carregado = false;

  AuthService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  String? get jwtToken => _jwtToken;
  String? get usuario => _usuario;
  PerfilAcesso get perfil => _perfil;
  bool get autenticado => _jwtToken != null && _jwtToken!.isNotEmpty;
  bool get carregado => _carregado;

  /// Retorna os cabeçalhos HTTP seguros (HTTPS + JWT opcional).
  Map<String, String> get headersSeguro {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (autenticado) {
      headers['Authorization'] = 'Bearer $_jwtToken';
    }
    return headers;
  }

  Future<void> carregarSessao() async {
    try {
      _jwtToken = await _storage.read(key: _keyToken);
      _usuario = await _storage.read(key: _keyUsuario);
      final perfilStr = await _storage.read(key: _keyPerfil);
      _perfil = PerfilAcesso.values.firstWhere(
        (p) => p.name == perfilStr,
        orElse: () => PerfilAcesso.publico,
      );
    } catch (_) {
      _jwtToken = null;
      _usuario = null;
      _perfil = PerfilAcesso.publico;
    }
    _carregado = true;
    notifyListeners();
  }

  /// Valida estrutura básica de um JWT (3 segmentos separados por ponto).
  static bool validarFormatoJwt(String token) {
    final partes = token.trim().split('.');
    return partes.length == 3 && partes.every((p) => p.isNotEmpty);
  }

  /// Realiza login configurando um JWT fornecido pelo ambiente de homologação
  /// ou gera um token de sessão local de demonstração para testes de perfil.
  Future<bool> entrarComJwt({
    required String usuario,
    required PerfilAcesso perfil,
    String? tokenExterno,
  }) async {
    final token = (tokenExterno != null && tokenExterno.trim().isNotEmpty)
        ? tokenExterno.trim()
        : _gerarJwtDemonstracao(usuario, perfil);

    if (!validarFormatoJwt(token)) {
      return false;
    }

    _jwtToken = token;
    _usuario = usuario.trim();
    _perfil = perfil;

    try {
      await _storage.write(key: _keyToken, value: _jwtToken);
      await _storage.write(key: _keyUsuario, value: _usuario);
      await _storage.write(key: _keyPerfil, value: _perfil.name);
    } catch (_) {}

    notifyListeners();
    return true;
  }

  Future<void> sair() async {
    _jwtToken = null;
    _usuario = null;
    _perfil = PerfilAcesso.publico;
    try {
      await _storage.delete(key: _keyToken);
      await _storage.delete(key: _keyUsuario);
      await _storage.delete(key: _keyPerfil);
    } catch (_) {}
    notifyListeners();
  }

  /// Gera um JWT estrutural para ambiente de demonstração/homologação offline.
  static String _gerarJwtDemonstracao(String usuario, PerfilAcesso perfil) {
    final header = base64Url.encode(utf8.encode(jsonEncode({
      'alg': 'HS256',
      'typ': 'JWT',
    })));
    final payload = base64Url.encode(utf8.encode(jsonEncode({
      'sub': usuario,
      'role': perfil.name,
      'iss': 'hidromonitor-rs-homologacao',
      'iat': DateTime.now().millisecondsSinceEpoch ~/ 1000,
    })));
    final sig = base64Url.encode(utf8.encode('demo-signature-$usuario'));
    return '$header.$payload.$sig'.replaceAll('=', '');
  }
}
