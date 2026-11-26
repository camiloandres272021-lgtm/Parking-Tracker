import 'package:flutter/material.dart';

/// Lista con estados de carga / error / vacío y pull-to-refresh.
class CargaLista extends StatelessWidget {
  final Future<List<dynamic>> futuro;
  final Future<void> Function() alRefrescar;
  final Widget Function(BuildContext, dynamic) itemBuilder;
  final String vacio;

  const CargaLista({
    super.key,
    required this.futuro,
    required this.alRefrescar,
    required this.itemBuilder,
    required this.vacio,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: futuro,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.cloud_off, size: 48),
                const SizedBox(height: 8),
                Text('${snap.error}', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: alRefrescar, child: const Text('Reintentar')),
              ]),
            ),
          );
        }
        final datos = snap.data ?? [];
        return RefreshIndicator(
          onRefresh: alRefrescar,
          child: datos.isEmpty
              ? ListView(children: [
                  SizedBox(height: 120, child: Center(child: Text(vacio))),
                ])
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  itemCount: datos.length,
                  itemBuilder: (c, i) => itemBuilder(c, datos[i]),
                ),
        );
      },
    );
  }
}
