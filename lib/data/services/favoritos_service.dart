import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritosService extends ChangeNotifier {
  static const _chave = 'favoritos_v1';
  Set<String> _favoritos = {};

  Set<String> get favoritos => _favoritos;

  Future<void> carregar() async {
    final prefs = await SharedPreferences.getInstance();
    final lista = prefs.getStringList(_chave) ?? [];
    _favoritos = lista.toSet();
    notifyListeners();
  }

  bool eFavorito(String codigo) => _favoritos.contains(codigo);

  Future<void> alternarFavorito(String codigo) async {
    if (_favoritos.contains(codigo)) {
      _favoritos.remove(codigo);
    } else {
      _favoritos.add(codigo);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_chave, _favoritos.toList());
    notifyListeners();
  }
}
