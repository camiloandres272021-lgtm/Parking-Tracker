import 'package:flutter/material.dart';
import '../utils.dart';

Future<String?> elegirMetodoPago(
  BuildContext context, {
  required String titulo,
}) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (_) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(titulo, style: Theme.of(context).textTheme.titleMedium),
          ),
          ListTile(
            leading: const Icon(Icons.payments),
            title: const Text('Efectivo'),
            onTap: () => Navigator.pop(context, 'efectivo'),
          ),
          ListTile(
            leading: const Icon(Icons.credit_card),
            title: const Text('Tarjeta'),
            onTap: () => Navigator.pop(context, 'tarjeta'),
          ),
          ListTile(
            leading: const Icon(Icons.account_balance),
            title: const Text('Transferencia'),
            onTap: () => Navigator.pop(context, 'transferencia'),
          ),
        ],
      ),
    ),
  );
}

Future<Map<String, String>?> mostrarDialogoPago(
  BuildContext context, {
  required List<dynamic> metodos,
  num? valor,
  num? minutos,
}) {
  return showDialog<Map<String, String>>(
    context: context,
    builder: (_) =>
        _DialogoPago(metodos: metodos, valor: valor, minutos: minutos),
  );
}

class _DialogoPago extends StatefulWidget {
  final List<dynamic> metodos;
  final num? valor;
  final num? minutos;

  const _DialogoPago({required this.metodos, this.valor, this.minutos});

  @override
  State<_DialogoPago> createState() => _DialogoPagoState();
}

class _DialogoPagoState extends State<_DialogoPago> {
  String? _metodo;
  final _referencia = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.metodos.isNotEmpty) {
      _metodo = '${(widget.metodos.first as Map)['id']}';
    }
  }

  @override
  void dispose() {
    _referencia.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Método de pago'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.valor != null) ...[
          Text('Total del servicio: ${dinero(widget.valor)}'),
          Text('Tiempo utilizado: ${duracion(widget.minutos)}'),
          const SizedBox(height: 8),
        ],
        const Text(
          'El pago quedará pendiente hasta que el administrador lo valide.',
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _metodo,
          decoration: const InputDecoration(labelText: 'Método'),
          items: [
            for (final item in widget.metodos)
              DropdownMenuItem(
                value: '${(item as Map)['id']}',
                child: Text('${item['nombre']}'),
              ),
          ],
          onChanged: (value) => setState(() => _metodo = value),
        ),
        TextField(
          controller: _referencia,
          maxLength: 120,
          decoration: const InputDecoration(labelText: 'Referencia (opcional)'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _metodo == null
            ? null
            : () => Navigator.pop(context, {
                'metodo': _metodo!,
                'referencia': _referencia.text.trim(),
              }),
        child: const Text('Enviar para revisión'),
      ),
    ],
  );
}
