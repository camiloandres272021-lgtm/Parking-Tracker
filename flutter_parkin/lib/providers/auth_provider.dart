import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api.dart';
import '../services/socket_service.dart';

class AuthProvider extends ChangeNotifier {
  final Api api = Api();
  final SocketService socket = SocketService();

  Map<String, dynamic>? usuario;
  bool cargando = true;

  bool get autenticado => api.token != null && usuario != null;
  String get nombre => (usuario?['nombre'] ?? '') as String;
  String get rol => (usuario?['rol'] ?? 'cliente') as String;

  AuthProvider() {
    api.onSesionExpirada = () => logout();
    _restaurar();
  }

  Future<void> _restaurar() async {
    final p = await SharedPreferences.getInstance();
    final t = p.getString('token');
    final u = p.getString('usuario');
    if (t != null && u != null) {
      api.token = t;
      usuario = jsonDecode(u) as Map<String, dynamic>;
    }
    socket.conectar(api.token);
    cargando = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final r = await api.login(email.trim().toLowerCase(), password);
    api.token = r['token'] as String;
    usuario = Map<String, dynamic>.from(r['usuario'] as Map);
    final p = await SharedPreferences.getInstance();
    await p.setString('token', api.token!);
    await p.setString('usuario', jsonEncode(usuario));
    socket.conectar(api.token);
    notifyListeners();
  }

  Future<void> registrar(String nombre, String email, String password) async {
    await api.registrar(nombre.trim(), email.trim().toLowerCase(), password);
    await login(email, password);
  }

  Future<void> logout() async {
    api.token = null;
    usuario = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('usuario');
    socket.conectar(null);
    notifyListeners();
  }
}
