import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils.dart';

class SedeDetalleScreen extends StatefulWidget {
  final Map<String, dynamic> sede;
  const SedeDetalleScreen({super.key, required this.sede});
  @override
  State<SedeDetalleScreen> createState() => _SedeDetalleScreenState();
}

class _SedeDetalleScreenState extends State<SedeDetalleScreen> {
  late final AuthProvider _auth;
  List<Map<String, dynamic>> _puestos = [];
  bool _cargando = true;
  String? _error;
  String? _nivel;
  Timer? _relojReservas;
  final Set<String> _expiracionesConsultadas = {};

  String get _sedeId => widget.sede['_id'] as String;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthProvider>();
    _cargar();
    _auth.socket.on('puesto_actualizado', _alCambiar);
    _relojReservas = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _actualizarContador(),
    );
  }

  @override
  void dispose() {
    _auth.socket.off('puesto_actualizado', _alCambiar);
    _relojReservas?.cancel();
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final r = await _auth.api.puestos(_sedeId);
      if (!mounted) return;
      setState(() {
        _puestos = r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _expiracionesConsultadas.removeWhere(
          (id) =>
              _puestos.any((p) => p['_id'] == id && _segundosRestantes(p) > 0),
        );
        _cargando = false;
        _error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = e.toString();
        });
      }
    }
  }

  int _segundosRestantes(Map<String, dynamic> puesto) {
    final expira = DateTime.tryParse('${puesto['reservaExpira'] ?? ''}');
    if (expira == null) return 0;
    final restantes = expira.difference(DateTime.now()).inSeconds;
    return restantes > 0 ? restantes : 0;
  }

  void _actualizarContador() {
    if (!mounted) return;
    final expirados = _puestos.where((p) {
      if (p['estado'] != 'reservado') return false;
      final id = '${p['_id']}';
      return _segundosRestantes(p) == 0 &&
          !_expiracionesConsultadas.contains(id);
    }).toList();

    if (_puestos.any((p) => p['estado'] == 'reservado')) {
      setState(() {});
    }

    if (expirados.isNotEmpty) {
      _expiracionesConsultadas.addAll(expirados.map((p) => '${p['_id']}'));
      _cargar();
    }
  }

  // El socket omite los datos privados; se recargan para identificar al titular.
  void _alCambiar(dynamic data) {
    if (!mounted || data is! Map) return;
    final p = Map<String, dynamic>.from(data);
    if (p['parqueaderoId'] != _sedeId) return;
    if (p['activo'] == false) {
      setState(() {
        _puestos.removeWhere((x) => x['_id'] == p['_id']);
      });
      return;
    }
    if (p['estado'] == 'reservado') {
      _cargar();
      return;
    }
    setState(() {
      final i = _puestos.indexWhere((x) => x['_id'] == p['_id']);
      if (i >= 0) {
        _puestos[i] = {
          ..._puestos[i],
          ...p,
          'esMiReserva': false,
          'reservaPlaca': null,
          'reservaExpira': null,
        };
      } else {
        _puestos.add(p);
      }
    });
  }

  List<String> get _niveles {
    final n =
        _puestos
            .map((p) => (p['nivel'] ?? '') as String)
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return n;
  }

  IconData _icono(String tipo) => switch (tipo) {
    'moto' => Icons.two_wheeler,
    'bicicleta' => Icons.pedal_bike,
    'discapacitado' => Icons.accessible,
    _ => Icons.directions_car,
  };

  Future<void> _tocar(Map<String, dynamic> p) async {
    final estado = p['estado'];
    if (estado == 'mantenimiento') {
      aviso(context, 'Este puesto está fuera de servicio por mantenimiento');
      return;
    }
    if (estado == 'reservado') {
      final miReserva = p['esMiReserva'] == true;
      if (!miReserva) {
        aviso(
          context,
          'Puesto apartado · ${_segundosRestantes(p)} s restantes',
        );
        return;
      }
      final accion = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Puesto ${p['numero']} apartado'),
          content: Text(
            'Reserva para ${p['reservaPlaca']}. '
            'Tienes ${_segundosRestantes(p)} segundos para llegar. '
            'Si el contador llega a cero, el puesto se liberará automáticamente.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, 'cancelar'),
              child: const Text('Cancelar apartado'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, 'llegada'),
              child: const Text('Ya llegué'),
            ),
          ],
        ),
      );
      if (!mounted || accion == null) return;
      try {
        if (accion == 'llegada') {
          await _auth.api.confirmarLlegada(p['_id'] as String);
          if (mounted) {
            aviso(context, 'Llegada confirmada; el puesto quedó ocupado');
          }
        } else {
          await _auth.api.cancelarReservaPuesto(p['_id'] as String);
          if (mounted) aviso(context, 'Apartado cancelado');
        }
        await _cargar();
      } catch (e) {
        if (mounted) aviso(context, e.toString(), error: true);
        await _cargar();
      }
      return;
    }

    if (estado != 'libre') {
      aviso(context, 'El puesto ${p['numero']} está ocupado');
      return;
    }

    final placa = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: Text('Registrar entrada · Puesto ${p['numero']}'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Placa del vehículo',
              hintText: 'ABC123 o ABC12D',
            ),
            onSubmitted: (value) =>
                Navigator.pop(context, value.trim().toUpperCase()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, controller.text.trim().toUpperCase()),
              child: const Text('Registrar entrada'),
            ),
          ],
        );
      },
    );
    if (!mounted) return;
    if (placa == null) return;
    if (!placaRegex.hasMatch(placa)) {
      aviso(
        context,
        'Formato de placa no válido (ABC123 o ABC12D)',
        error: true,
      );
      return;
    }
    try {
      if (_auth.rol == 'cliente') {
        await _auth.api.reservarPuesto(p['_id'] as String, placa);
        if (mounted) {
          aviso(context, 'Puesto apartado. Tienes 1 minuto para llegar.');
        }
      } else {
        await _auth.api.registrarEntrada(
          puestoId: p['_id'] as String,
          placa: placa,
        );
        if (mounted) aviso(context, 'Entrada registrada');
      }
      await _cargar();
    } catch (e) {
      if (mounted) aviso(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final niveles = _niveles;
    _nivel ??= niveles.isNotEmpty ? niveles.first : null;
    final visibles =
        _puestos.where((p) => _nivel == null || p['nivel'] == _nivel).toList()
          ..sort((a, b) => '${a['numero']}'.compareTo('${b['numero']}'));
    final libres = visibles.where((p) => p['estado'] == 'libre').length;

    return Scaffold(
      appBar: AppBar(title: Text(widget.sede['nombre'] ?? 'Parqueadero')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _cargar,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                if (niveles.length > 1)
                  SizedBox(
                    height: 52,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      children: [
                        for (final n in niveles)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(n),
                              selected: n == _nivel,
                              onSelected: (_) => setState(() => _nivel = n),
                            ),
                          ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      _leyenda(Colors.green, 'Libre'),
                      _leyenda(Colors.orange, 'Apartado'),
                      _leyenda(Colors.red, 'Ocupado'),
                      const Spacer(),
                      Text(
                        '$libres libres',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _cargar,
                    child: GridView.builder(
                      padding: const EdgeInsets.all(12),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 84,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 0.9,
                          ),
                      itemCount: visibles.length,
                      itemBuilder: (_, i) {
                        final p = visibles[i];
                        final c = colorEstado('${p['estado']}');
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _tocar(p),
                          child: Container(
                            decoration: BoxDecoration(
                              color: c.withValues(alpha: 0.15),
                              border: Border.all(color: c, width: 1.5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(_icono('${p['tipo']}'), color: c),
                                const SizedBox(height: 2),
                                Text(
                                  '${p['numero']}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                                if (p['estado'] == 'reservado')
                                  Text(
                                    '${_segundosRestantes(p)} s',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: c,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _leyenda(Color c, String t) => Padding(
    padding: const EdgeInsets.only(right: 12),
    child: Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(t, style: const TextStyle(fontSize: 12)),
      ],
    ),
  );
}
