import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../providers/auth_provider.dart';
import '../utils.dart';
import 'carga.dart';
import 'pago_dialog.dart';

class HistorialScreen extends StatefulWidget {
  const HistorialScreen({super.key});
  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  late final AuthProvider _auth;
  late Future<List<dynamic>> _futuro;
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthProvider>();
    _futuro = _cargar();
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    _auth.socket.on('registro_actualizado', _alCambiarRegistro);
    _auth.socket.on('puesto_actualizado', _alCambiarRegistro);
  }

  @override
  void dispose() {
    _reloj?.cancel();
    _auth.socket.off('registro_actualizado', _alCambiarRegistro);
    _auth.socket.off('puesto_actualizado', _alCambiarRegistro);
    super.dispose();
  }

  Future<List<dynamic>> _cargar() async {
    final registros = await _auth.api.historial();
    return registros;
  }

  void _alCambiarRegistro(dynamic _) {
    if (mounted) _refrescar();
  }

  Future<void> _refrescar() async {
    if (mounted) {
      setState(() {
        _futuro = _cargar();
      });
    }
  }

  Future<void> _registrarSalida(Map r) async {
    try {
      final respuesta = await _auth.api.registrarSalida(r['_id'] as String);
      if (!mounted) return;
      final registro = Map<String, dynamic>.from(respuesta['registro'] as Map);
      registro['_id'] = respuesta['registro']['_id'];
      await _solicitarPago(registro);
    } catch (e) {
      if (mounted) aviso(context, e.toString(), error: true);
    }
    _refrescar();
  }

  Future<void> _solicitarPago(Map r) async {
    try {
      final metodos = await _auth.api.metodosPago();
      if (!mounted) return;
      final seleccion = await mostrarDialogoPago(
        context,
        metodos: metodos,
        valor: r['valorCobrado'] as num?,
        minutos: r['minutosUtilizados'] as num? ?? r['minutos'] as num?,
      );
      if (seleccion == null || !mounted) return;
      await _auth.api.solicitarPago(
        registroId: r['_id'] as String,
        metodo: seleccion['metodo']!,
        referencia: seleccion['referencia'] ?? '',
      );
      if (mounted) {
        aviso(context, 'Pago enviado para validación del administrador');
      }
    } catch (e) {
      if (mounted) aviso(context, e.toString(), error: true);
    }
    _refrescar();
  }

  @override
  Widget build(BuildContext context) {
    return CargaLista(
      futuro: _futuro,
      alRefrescar: _refrescar,
      vacio: 'Todavía no tienes visitas registradas',
      itemBuilder: (context, r) {
        final dentro = r['estado'] == 'activo';
        final faltaFinalizar = dentro && r['horaSalida'] == null;
        final puesto = r['puesto'] is Map ? r['puesto'] as Map : null;
        final tieneFactura = r['facturaId'] != null;
        final pago = r['pago'] is Map ? r['pago'] as Map : null;
        final estadoPago = '${r['estadoPago'] ?? 'pendiente'}';
        final minutos = minutosUsadosRegistro(r);
        final valor = totalEstimadoRegistro(r);
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '${r['placa']}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    if (faltaFinalizar)
                      const Chip(
                        label: Text('En uso'),
                        visualDensity: VisualDensity.compact,
                      )
                    else if (tieneFactura || r['horaSalida'] != null)
                      Text(
                        dinero(valor),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                  ],
                ),
                Text(
                  '${r['parqueadero'] ?? ''}${puesto != null ? ' · Puesto ${puesto['numero']}' : ''}',
                ),
                const SizedBox(height: 4),
                Text('Entrada: ${fecha(r['horaEntrada'])}'),
                if (faltaFinalizar) ...[
                  const SizedBox(height: 8),
                  Text('Tiempo de uso: ${duracion(minutos)}'),
                  Text(
                    'Valor estimado: ${dinero(valor)} · \$2.000 COP por hora iniciada',
                  ),
                ],
                if (r['horaSalida'] != null)
                  Text(
                    'Servicio finalizado: ${fecha(r['horaSalida'])}  (${duracion(r['minutos'] as num?)})',
                  ),
                if (r['horaSalida'] != null) ...[
                  Text('Pago: ${estadoPago.toUpperCase()}'),
                  Text(
                    'Vehículo: ${r['estadoVehiculo'] == 'libre' ? 'LIBRE' : 'EN PROCESO DE SALIDA'}',
                  ),
                  if (pago != null && pago['estado'] == 'pendiente')
                    const Text(
                      'El pago está pendiente de validación del administrador.',
                    ),
                  if (pago != null && pago['estado'] == 'rechazado')
                    const Text(
                      'El pago fue rechazado. Puedes enviar una nueva solicitud.',
                    ),
                  if (estadoPago == 'pagado')
                    const Text(
                      'Pago confirmado. El puesto se libera cuando se registre la salida física.',
                    ),
                ],
                if (faltaFinalizar)
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonal(
                      onPressed: () => _registrarSalida(r),
                      child: const Text('Finalizar parqueadero'),
                    ),
                  ),
                if (r['horaSalida'] != null &&
                    estadoPago != 'pagado' &&
                    pago?['estado'] != 'pendiente')
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonal(
                      onPressed: () => _solicitarPago(r),
                      child: Text(
                        pago?['estado'] == 'rechazado'
                            ? 'Enviar nuevo pago'
                            : 'Elegir método de pago',
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
