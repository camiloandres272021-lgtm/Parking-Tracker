import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils.dart';
import 'pago_dialog.dart';

class PagosScreen extends StatefulWidget {
  const PagosScreen({super.key});
  @override
  State<PagosScreen> createState() => _PagosScreenState();
}

class _PagosScreenState extends State<PagosScreen> {
  late final AuthProvider _auth;
  late Future<List<Map<String, dynamic>>> _futuro;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthProvider>();
    _futuro = _cargar();
  }

  Future<List<Map<String, dynamic>>> _cargar() async {
    final registros = await _auth.api.historial();
    return registros
        .whereType<Map>()
        .map((registro) => Map<String, dynamic>.from(registro))
        .where((registro) {
          final activo =
              registro['estado'] == 'activo' && registro['horaSalida'] == null;
          final finalizado = registro['horaSalida'] != null;
          return activo || (finalizado && registro['estadoPago'] != 'pagado');
        })
        .toList();
  }

  Future<void> _refrescar() async {
    setState(() => _futuro = _cargar());
    await _futuro;
  }

  bool _estaEnRevision(Map<String, dynamic> registro) {
    final pago = registro['pago'];
    return pago is Map && pago['estado'] == 'pendiente';
  }

  int _totalPendiente(List<Map<String, dynamic>> registros) {
    return registros.fold<int>(0, (total, registro) {
      final finalizado = registro['horaSalida'] != null;
      if (finalizado && !_estaEnRevision(registro)) {
        return total + totalEstimadoRegistro(registro);
      }
      return total;
    });
  }

  Future<void> _pagar(Map<String, dynamic> registro) async {
    try {
      final metodos = await _auth.api.metodosPago();
      if (!mounted) return;
      if (metodos.isEmpty) {
        aviso(context, 'No hay métodos de pago disponibles.', error: true);
        return;
      }
      final seleccion = await mostrarDialogoPago(
        context,
        metodos: metodos,
        valor: totalEstimadoRegistro(registro),
        minutos:
            registro['minutosUtilizados'] as num? ??
            registro['minutos'] as num? ??
            minutosUsadosRegistro(registro),
      );
      if (seleccion == null || !mounted) return;
      await _auth.api.solicitarPago(
        registroId: registro['_id'] as String,
        metodo: seleccion['metodo']!,
        referencia: seleccion['referencia'] ?? '',
      );
      if (!mounted) return;
      aviso(context, 'Pago enviado para validación del administrador.');
      await _refrescar();
    } catch (e) {
      if (mounted) aviso(context, e.toString(), error: true);
    }
  }

  Widget _construirRegistro(Map<String, dynamic> registro) {
    final activo =
        registro['estado'] == 'activo' && registro['horaSalida'] == null;
    final enRevision = _estaEnRevision(registro);
    final pago = registro['pago'];
    final rechazado = pago is Map && pago['estado'] == 'rechazado';
    final valor = totalEstimadoRegistro(registro);
    final puesto = registro['puesto'] is Map ? registro['puesto'] as Map : null;
    final estado = activo
        ? 'En curso · valor estimado'
        : enRevision
        ? 'Pago enviado · pendiente de validación'
        : rechazado
        ? 'Pago rechazado'
        : 'Pendiente de pago';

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
                  '${registro['placa'] ?? 'Vehículo'}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  dinero(valor),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${registro['parqueadero'] ?? ''}'
              '${puesto != null ? ' · Puesto ${puesto['numero']}' : ''}',
            ),
            Text('Entrada: ${fecha(registro['horaEntrada'])}'),
            Text('Estado: $estado'),
            if (activo)
              const Text(
                'El valor final se confirma al finalizar el servicio.',
              ),
            if (!activo && !enRevision)
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(
                  onPressed: () => _pagar(registro),
                  child: Text(rechazado ? 'Enviar nuevo pago' : 'Pagar'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _futuro,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off, size: 48),
                  const SizedBox(height: 8),
                  Text('${snapshot.error}', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _refrescar,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          );
        }

        final registros = snapshot.data ?? [];
        final total = _totalPendiente(registros);
        return RefreshIndicator(
          onRefresh: _refrescar,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total pendiente de pago'),
                      const SizedBox(height: 4),
                      Text(
                        dinero(total),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const Text(
                        'No incluye pagos que esperan validación ni servicios en curso.',
                      ),
                    ],
                  ),
                ),
              ),
              if (registros.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(child: Text('No tienes pagos pendientes.')),
                ),
              for (final registro in registros) _construirRegistro(registro),
            ],
          ),
        );
      },
    );
  }
}
