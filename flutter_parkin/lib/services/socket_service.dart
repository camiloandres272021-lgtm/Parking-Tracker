import 'package:socket_io_client/socket_io_client.dart' as io;
import '../config.dart';

/// Una sola conexión para toda la app. Con token entra a su sala privada
/// (notificaciones); sin token queda como visitante (plano en vivo).
class SocketService {
  io.Socket? _socket;

  void conectar(String? token) {
    desconectar();
    _socket = io.io(
      apiUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({if (token != null) 'token': token})
          .enableReconnection()
          .build(),
    );
  }

  void on(String evento, void Function(dynamic) fn) => _socket?.on(evento, fn);
  void off(String evento, [void Function(dynamic)? fn]) => _socket?.off(evento, fn);

  void desconectar() {
    _socket?.dispose();
    _socket = null;
  }
}
