import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

final _dinero = NumberFormat.currency(
  locale: 'es_CO',
  symbol: '\$',
  decimalDigits: 0,
);
final _fecha = DateFormat('dd/MM/yyyy HH:mm');

String dinero(num? v) => v == null ? '—' : _dinero.format(v);

String fecha(dynamic iso) {
  if (iso == null) return '—';
  final d = DateTime.tryParse('$iso');
  return d == null ? '—' : _fecha.format(d.toLocal());
}

String duracion(num? minutos) {
  if (minutos == null) return '—';
  final h = minutos ~/ 60, m = (minutos % 60).round();
  return h > 0 ? '${h}h ${m}min' : '${m}min';
}

int minutosUsadosRegistro(Map registro) {
  final inicio = DateTime.tryParse('${registro['horaEntrada'] ?? ''}');
  final fin =
      DateTime.tryParse('${registro['horaSalida'] ?? ''}') ?? DateTime.now();
  if (inicio == null) return 0;
  return (fin.difference(inicio).inSeconds / 60)
      .ceil()
      .clamp(0, 1000000)
      .toInt();
}

int totalEstimadoRegistro(Map registro) {
  final horas = (minutosUsadosRegistro(registro) / 60).ceil().clamp(1, 1000000);
  final registrado = registro['valorCobrado'] as num?;
  return (registrado ?? horas * 2000).round();
}

// Placa colombiana: ABC123 (carro) o ABC12D (moto).
final placaRegex = RegExp(r'^(?:[A-Z]{3}\d{3}|[A-Z]{3}\d{2}[A-Z])$');

void aviso(BuildContext context, String texto, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: error ? Colors.red.shade700 : null,
      ),
    );
}

Color colorEstado(String estado) => switch (estado) {
  'libre' => Colors.green,
  'ocupado' => Colors.red,
  'reservado' => Colors.orange,
  _ => Colors.grey,
};
