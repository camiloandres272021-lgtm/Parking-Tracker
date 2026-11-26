import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'sede_detalle_screen.dart';
import 'carga.dart';

class SedesScreen extends StatefulWidget {
  const SedesScreen({super.key});
  @override
  State<SedesScreen> createState() => _SedesScreenState();
}

class _SedesScreenState extends State<SedesScreen> {
  late Future<List<dynamic>> _futuro;
  late final AuthProvider _auth;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthProvider>();
    _futuro = _auth.api.resumenSedes();
    _auth.socket.on('puesto_actualizado', _refrescar);
  }

  @override
  void dispose() {
    _auth.socket.off('puesto_actualizado', _refrescar);
    super.dispose();
  }

  void _refrescar([dynamic _]) {
    if (!mounted) return;
    setState(() {
      _futuro = _auth.api.resumenSedes();
    });
  }

  @override
  Widget build(BuildContext context) {
    return CargaLista(
      futuro: _futuro,
      alRefrescar: () async => _refrescar(),
      vacio: 'No hay parqueaderos registrados',
      itemBuilder: (context, sede) {
        final total = (sede['total'] ?? 0) as int;
        final libres = (sede['libres'] ?? 0) as int;
        final ocupacion = total == 0 ? 0.0 : (total - libres) / total;
        final color = ocupacion > 0.9
            ? Colors.red
            : (ocupacion > 0.7 ? Colors.orange : Colors.green);
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            contentPadding: const EdgeInsets.all(14),
            title: Text(
              sede['nombre'] ?? '',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((sede['direccion'] ?? '').toString().isNotEmpty)
                    Text(sede['direccion']),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: ocupacion.toDouble(),
                    color: color,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 6),
                  Text('$libres libres de $total puestos'),
                ],
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    SedeDetalleScreen(sede: Map<String, dynamic>.from(sede)),
              ),
            ),
          ),
        );
      },
    );
  }
}
