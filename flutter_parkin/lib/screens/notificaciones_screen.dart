import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils.dart';

class NotificacionesScreen extends StatefulWidget {
  const NotificacionesScreen({super.key});
  @override
  State<NotificacionesScreen> createState() => _NotificacionesScreenState();
}

class _NotificacionesScreenState extends State<NotificacionesScreen> {
  late final AuthProvider _auth;
  List<dynamic> _items = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthProvider>();
    _cargar();
    _auth.socket.on('notificacion', _alLlegar);
  }

  @override
  void dispose() {
    _auth.socket.off('notificacion', _alLlegar);
    super.dispose();
  }

  void _alLlegar(dynamic n) {
    if (mounted && n is Map) setState(() => _items.insert(0, Map<String, dynamic>.from(n)));
  }

  Future<void> _cargar() async {
    try {
      final r = await _auth.api.notificaciones();
      if (!mounted) return;
      setState(() {
        _items = (r['notificaciones'] as List?) ?? [];
        _cargando = false;
        _error = null;
      });
      if (((r['noLeidas'] ?? 0) as int) > 0) {
        await _auth.api.leerTodas(); // se muestran como nuevas esta vez y quedan leídas
      }
    } catch (e) {
      if (mounted) setState(() { _cargando = false; _error = e.toString(); });
    }
  }

  IconData _icono(String t) => switch (t) {
        'pago_confirmado' => Icons.check_circle_outline,
        'reserva_por_vencer' => Icons.timer_outlined,
        'reserva_vencida' => Icons.event_busy,
        _ => Icons.info_outline,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notificaciones')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : RefreshIndicator(
                  onRefresh: _cargar,
                  child: _items.isEmpty
                      ? ListView(children: const [SizedBox(height: 120, child: Center(child: Text('Sin notificaciones')))])
                      : ListView.separated(
                          itemCount: _items.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, i) {
                            final n = _items[i] as Map;
                            final nueva = n['leida'] == false;
                            return ListTile(
                              leading: Icon(_icono('${n['tipo']}')),
                              title: Text('${n['titulo']}',
                                  style: TextStyle(fontWeight: nueva ? FontWeight.bold : FontWeight.normal)),
                              subtitle: Text('${n['mensaje']}\n${fecha(n['createdAt'])}'),
                              isThreeLine: true,
                              tileColor: nueva ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3) : null,
                            );
                          },
                        ),
                ),
    );
  }
}
