# Parking Tracker – App Flutter (clientes)

App Flutter para que clientes consulten parqueaderos, aparten un puesto por 60 segundos,
confirmen su llegada, vean el contador y el valor estimado, finalicen su servicio y envíen un pago
para revisión del administrador. El pago no libera automáticamente el puesto.

## Puesta en marcha
1. Instala Flutter (3.33+), abre la terminal en la carpeta `parqueadero_app` y descarga las dependencias:
   ```
   flutter pub get
   ```
2. Inicia el backend. Para abrir el panel de administración y la app cliente juntos en Edge, ejecuta:
   ```
   .\iniciar.bat
   ```
   El panel web queda en `http://localhost:5173/admin` y Flutter abre la app cliente.
   Para iniciar solo la app cliente:
   ```
   flutter run -d edge --dart-define=API_URL=http://localhost:3000
   ```
   Para Android, conecta un emulador o celular y ejecuta:
   ```
   flutter run --dart-define=API_URL=http://10.0.2.2:3000
   ```
   Para un celular real, reemplaza `10.0.2.2` por la IP local de tu PC.
3. En Android ya está habilitado el acceso a Internet y HTTP para desarrollo local. En producción usa HTTPS y desactiva `android:usesCleartextTraffic` en `android/app/src/main/AndroidManifest.xml`.
4. Si usas otro backend, cambia `API_URL` en el comando:
   ```
   flutter run -d edge --dart-define=API_URL=https://tu-backend.onrender.com
   ```
   Levanta el backend y carga los datos iniciales antes de iniciar la app. La tarifa inicial es
   $2.000 COP por hora iniciada. El cliente selecciona el método y envía la solicitud; solo un
   administrador puede confirmar o rechazar el pago. Al confirmar el pago en el panel web
   (`/admin`), se registra automáticamente la salida y se libera el puesto.

## Estructura
- `lib/services/api.dart` – cliente HTTP (JWT en `Authorization`, errores legibles, cierre de sesión en 401).
- `lib/services/socket_service.dart` – disponibilidad en vivo de puestos.
- `lib/providers/auth_provider.dart` – sesión persistente (shared_preferences).
- `lib/screens/` – login/registro, sedes, reserva temporal, contador de uso, finalización del servicio y solicitud de pago.

## Pendiente / ideas
- Comprobante PDF (`GET /registros/:id/comprobante`), login con Google/teléfono (Firebase), modo visitante,
  notificaciones push (FCM).
