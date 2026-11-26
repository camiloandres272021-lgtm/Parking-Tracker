import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils.dart';

class ReservarScreen extends StatefulWidget {
  final Map<String, dynamic> sede;
  final Map<String, dynamic> puesto;
  const ReservarScreen({super.key, required this.sede, required this.puesto});
  @override
  State<ReservarScreen> createState() => _ReservarScreenState();
}

class _ReservarScreenState extends State<ReservarScreen> {
  final _form = GlobalKey<FormState>();
  final _placa = TextEditingController();
  late DateTime _inicio = DateTime.now().add(const Duration(minutes: 10));
  int _horas = 2;
  bool _enviando = false;
  int? _estimado;

  static const _opcionesHoras = [1, 2, 3, 4, 6, 8, 12, 24];

  // El tipo de vehículo sale del tipo de puesto (igual que en el backend).
  String get _tipoVehiculo => switch ('${widget.puesto['tipo']}') {
        'moto' => 'moto',
        'bicicleta' => 'bicicleta',
        _ => 'carro',
      };

  DateTime get _fin => _inicio.add(Duration(hours: _horas));

  @override
  void initState() {
    super.initState();
    _estimar();
  }

  @override
  void dispose() {
    _placa.dispose();
    super.dispose();
  }

  Future<void> _estimar() async {
    try {
      final r = await context.read<AuthProvider>().api
          .estimar(widget.sede['_id'] as String, _tipoVehiculo, _horas * 60);
      if (mounted) setState(() => _estimado = (r['valor'] as num?)?.round());
    } catch (_) {
      if (mounted) setState(() => _estimado = null);
    }
  }

  Future<void> _elegirFechaHora() async {
    final ahora = DateTime.now();
    final fecha = await showDatePicker(
      context: context,
      initialDate: _inicio,
      firstDate: ahora,
      lastDate: ahora.add(const Duration(days: 30)),
    );
    if (fecha == null || !mounted) return;
    final hora = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_inicio));
    if (hora == null) return;
    setState(() => _inicio = DateTime(fecha.year, fecha.month, fecha.day, hora.hour, hora.minute));
  }

  Future<void> _reservar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _enviando = true);
    try {
      await context.read<AuthProvider>().api.crearReserva(
            puestoId: widget.puesto['_id'] as String,
            placa: _placa.text.trim().toUpperCase(),
            tipoVehiculo: _tipoVehiculo,
            inicio: _inicio,
            fin: _fin,
          );
      if (!mounted) return;
      aviso(context, 'Reserva creada correctamente');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) aviso(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Reservar puesto ${widget.puesto['numero']}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${widget.sede['nombre']} · ${widget.puesto['nivel']}',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('Tipo de vehículo: $_tipoVehiculo'),
            const SizedBox(height: 20),
            TextFormField(
              controller: _placa,
              textCapitalization: TextCapitalization.characters,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'Placa',
                hintText: 'ABC123 (carro) o ABC12D (moto)',
                border: OutlineInputBorder(),
              ),
              validator: (v) => placaRegex.hasMatch((v ?? '').trim().toUpperCase())
                  ? null
                  : 'Formato colombiano: ABC123 o ABC12D',
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _elegirFechaHora,
              icon: const Icon(Icons.schedule),
              label: Text('Inicio: ${fecha(_inicio.toIso8601String())}'),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _horas,
              decoration: const InputDecoration(labelText: 'Duración', border: OutlineInputBorder()),
              items: [for (final h in _opcionesHoras) DropdownMenuItem(value: h, child: Text('$h ${h == 1 ? 'hora' : 'horas'}'))],
              onChanged: (v) {
                if (v == null) return;
                setState(() => _horas = v);
                _estimar();
              },
            ),
            const SizedBox(height: 8),
            Text('Termina: ${fecha(_fin.toIso8601String())}', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 20),
            Card(
              child: ListTile(
                leading: const Icon(Icons.calculate_outlined),
                title: const Text('Costo estimado'),
                trailing: Text(dinero(_estimado),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _enviando ? null : _reservar,
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              child: _enviando
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Confirmar reserva'),
            ),
          ]),
        ),
      ),
    );
  }
}
