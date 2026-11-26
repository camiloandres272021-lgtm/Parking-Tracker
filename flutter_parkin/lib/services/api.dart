import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class ApiError implements Exception {
  final String mensaje;
  final int? status;
  ApiError(this.mensaje, [this.status]);
  @override
  String toString() => mensaje;
}

class Api {
  String? token;
  void Function()? onSesionExpirada;

  Uri _uri(String ruta, [Map<String, dynamic>? query]) {
    final q = <String, String>{};
    query?.forEach((k, v) {
      if (v != null && '$v'.isNotEmpty) q[k] = '$v';
    });
    return Uri.parse(
      '$apiUrl$ruta',
    ).replace(queryParameters: q.isEmpty ? null : q);
  }

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Future<Map<String, dynamic>> _enviar(
    String metodo,
    String ruta, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
  }) async {
    http.Response r;
    try {
      final uri = _uri(ruta, query);
      final cuerpo = body == null ? null : jsonEncode(body);
      const t = Duration(seconds: 20);
      switch (metodo) {
        case 'POST':
          r = await http.post(uri, headers: _headers, body: cuerpo).timeout(t);
          break;
        case 'PUT':
          r = await http.put(uri, headers: _headers, body: cuerpo).timeout(t);
          break;
        case 'DELETE':
          r = await http.delete(uri, headers: _headers, body: cuerpo).timeout(t);
          break;
        default:
          r = await http.get(uri, headers: _headers).timeout(t);
      }
    } on TimeoutException {
      throw ApiError('El servidor no respondió a tiempo en $apiUrl');
    } on http.ClientException catch (e) {
      throw ApiError(
        'No se pudo conectar con el servidor en $apiUrl: ${e.message}',
      );
    }

    Map<String, dynamic> data = {};
    if (r.body.isNotEmpty) {
      try {
        final d = jsonDecode(r.body);
        if (d is Map<String, dynamic>) data = d;
      } catch (_) {}
    }
    if (r.statusCode >= 400) {
      if (r.statusCode == 401 && token != null && !ruta.startsWith('/auth')) {
        onSesionExpirada?.call();
      }
      throw ApiError(_mensajeDe(data) ?? 'Error ${r.statusCode}', r.statusCode);
    }
    return data;
  }

  String? _mensajeDe(Map<String, dynamic> d) {
    final e = d['error'] ?? d['message'];
    if (e is String) return e;
    if (e is List && e.isNotEmpty) return e.first.toString();
    return null;
  }

  // ---- Auth
  Future<Map<String, dynamic>> login(String email, String password) => _enviar(
    'POST',
    '/auth/login',
    body: {'email': email, 'password': password},
  );

  Future<void> registrar(String nombre, String email, String password) =>
      _enviar(
        'POST',
        '/auth/registrar-cliente',
        body: {'nombre': nombre, 'email': email, 'password': password},
      );

  // ---- Sedes y puestos (públicos)
  Future<List<dynamic>> resumenSedes() async =>
      (await _enviar('GET', '/parqueaderos/resumen'))['parqueaderos'] ?? [];

  Future<List<dynamic>> puestos(String parqueaderoId) async =>
      (await _enviar(
        'GET',
        '/puestos',
        query: {'parqueaderoId': parqueaderoId},
      ))['puestos'] ??
      [];

  Future<Map<String, dynamic>> reservarPuesto(String puestoId, String placa) =>
      _enviar('POST', '/puestos/$puestoId/reservar', body: {'placa': placa});

  Future<void> confirmarLlegada(String puestoId) =>
      _enviar('POST', '/puestos/$puestoId/llegada');

  Future<void> cancelarReservaPuesto(String puestoId) =>
      _enviar('DELETE', '/puestos/$puestoId/reserva');

  Future<void> registrarEntrada({
    required String puestoId,
    required String placa,
  }) => _enviar(
    'POST',
    '/registros/entrada',
    body: {'puestoId': puestoId, 'placa': placa},
  );

  Future<Map<String, dynamic>> registrarSalida(String registroId) =>
      _enviar('PUT', '/registros/$registroId/salida');

  Future<List<dynamic>> metodosPago() async =>
      (await _enviar('GET', '/pagos/metodos'))['metodos'] ?? [];

  Future<Map<String, dynamic>> solicitarPago({
    required String registroId,
    required String metodo,
    String referencia = '',
  }) => _enviar(
    'POST',
    '/pagos',
    body: {
      'registroId': registroId,
      'metodo': metodo,
      'referencia': referencia,
    },
  );

  // ---- Historial
  Future<List<dynamic>> historial() async =>
      (await _enviar(
        'GET',
        '/registros/historial',
        query: {'limit': 50},
      ))['registros'] ??
      [];

  Future<Map<String, dynamic>> estimar(
    String parqueaderoId,
    String tipo,
    int minutos,
  ) async =>
      throw ApiError('Las reservas no están disponibles en este backend');

  Future<List<dynamic>> reservas() async =>
      throw ApiError('Las reservas no están disponibles en este backend');

  Future<void> crearReserva({
    required String puestoId,
    required String placa,
    required String tipoVehiculo,
    required DateTime inicio,
    required DateTime fin,
  }) async =>
      throw ApiError('Las reservas no están disponibles en este backend');

  Future<void> cancelarReserva(String id) async =>
      throw ApiError('Las reservas no están disponibles en este backend');

  Future<List<dynamic>> pagos() async =>
      throw ApiError('Los pagos no están disponibles en este backend');

  Future<void> pagar({
    String? facturaId,
    String? reservaId,
    required String metodo,
  }) async => throw ApiError('Los pagos no están disponibles en este backend');

  Future<Map<String, dynamic>> notificaciones() async =>
      throw ApiError('Las notificaciones no están disponibles en este backend');

  Future<void> leerTodas() async =>
      throw ApiError('Las notificaciones no están disponibles en este backend');
}
