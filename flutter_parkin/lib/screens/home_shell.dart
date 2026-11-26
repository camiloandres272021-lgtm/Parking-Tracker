import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'sedes_screen.dart';
import 'historial_screen.dart';
import 'pagos_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _indice = 0;
  late final AuthProvider _auth;

  static const _titulos = ['Parqueaderos', 'Historial', 'Pagos'];

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthProvider>();
  }

  @override
  Widget build(BuildContext context) {
    if (_auth.rol != 'cliente') {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Panel de administración'),
          actions: [
            IconButton(
              tooltip: 'Cerrar sesión',
              onPressed: _auth.logout,
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.admin_panel_settings, size: 56),
                SizedBox(height: 16),
                Text(
                  'Esta cuenta no es de cliente.',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  'Abre el panel web de Mallplaza para gestionar puestos, pagos y salidas.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }
    const paginas = [SedesScreen(), HistorialScreen(), PagosScreen()];
    return Scaffold(
      appBar: AppBar(
        title: Text(_titulos[_indice]),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'salir') _auth.logout();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: false,
                child: Text('${_auth.nombre}\n(${_auth.rol})'),
              ),
              const PopupMenuItem(value: 'salir', child: Text('Cerrar sesión')),
            ],
          ),
        ],
      ),
      body: IndexedStack(index: _indice, children: paginas),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) => setState(() => _indice = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.local_parking),
            label: 'Sedes',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'Historial'),
          NavigationDestination(icon: Icon(Icons.payments), label: 'Pagos'),
        ],
      ),
    );
  }
}
