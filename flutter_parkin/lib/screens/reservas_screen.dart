import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils.dart';
import 'carga.dart';
import 'pago_dialog.dart';

class ReservasScreen extends StatefulWidget {
  const ReservasScreen({super.key});
  @override
  State<ReservasScreen> createState() => _ReservasScreenState();
}

class _ReservasScreenState extends State<ReservasScreen> {
  late final AuthProvider _auth;
  late Future<List<dynamic>> _futuro;
  Set<String> _pagadas = {};

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthProvider>();
    _futuro = _cargar();
    _auth.socket.on('notificacion', _refrescar);
  }

  @override
  void dispose() {
    _auth.socket.off('notificacion', _refrescar);
    super.dispose();
  }

  Future<List<dynamic>> _cargar() async {
    final reservas = await _auth.api.reservas();
    try {
      final pagos = await _auth.api.pagos();
      _pagadas = pagos
          .map((p) => '${p['reserva']}')
          .where((s) => s != 'null')
          .toSet();
    } catch (_) {}
    return reservas;
  }

  void _refrescar([dynamic _]) {
    if (!mounted) return;
    setState(() {
      _futuro = _cargar();
    });
  }

  Future<void> _cancelar(Map r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancelar reserva'),
        content: Text('¿Cancelar la reserva de la placa ${r['placa']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _auth.api.cancelarReserva(r['_id'] as String);
      if (mounted) aviso(context, 'Reserva cancelada');
    } catch (e) {
      if (mounted) aviso(context, e.toString(), error: true);
    }
    _refrescar();
  }

  Future<void> _pagar(Map r) async {
    final metodo = await elegirMetodoPago(
      context,
      titulo: 'Pagar reserva ${r['placa']}',
    );
    if (metodo == null) return;
    try {
      await _auth.api.pagar(reservaId: r['_id'] as String, metodo: metodo);
      if (mounted) aviso(context, 'Pago registrado');
    } catch (e) {
      if (mounted) aviso(context, e.toString(), error: true);
    }
    _refrescar();
  }

  Color _color(String e) => switch (e) {
    'activa' => Colors.green,
    'cumplida' => Colors.blue,
    'vencida' => Colors.orange,
    _ => Colors.grey,
  };

  @override
  Widget build(BuildContext context) {
    return CargaLista(
      futuro: _futuro,
      alRefrescar: () async => _refrescar(),
      vacio: 'Aún no tienes reservas.\nElige un parqueadero y un puesto libre.',
      itemBuilder: (context, r) {
        final puesto = r['puesto'] is Map ? r['puesto'] as Map : null;
        final activa = r['estado'] == 'activa';
        final pagada = _pagadas.contains('${r['_id']}');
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
                    Chip(
                      label: Text('${r['estado']}'),
                      backgroundColor: _color(
                        '${r['estado']}',
                      ).withValues(alpha: 0.15),
                      side: BorderSide(color: _color('${r['estado']}')),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                if (puesto != null)
                  Text('Puesto ${puesto['numero']} · ${puesto['nivel']}'),
                const SizedBox(height: 4),
                Text('${fecha(r['inicio'])}  →  ${fecha(r['fin'])}'),
                if (pagada)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle, size: 16, color: Colors.green),
                        SizedBox(width: 4),
                        Text('Pagada'),
                      ],
                    ),
                  ),
                if (activa)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => _cancelar(r),
                        child: const Text('Cancelar'),
                      ),
                      if (!pagada)
                        FilledButton.tonal(
                          onPressed: () => _pagar(r),
                          child: const Text('Pagar'),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
