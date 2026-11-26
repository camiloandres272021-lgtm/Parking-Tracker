// URL del backend. Cámbiala al compilar:
//   flutter run --dart-define=API_URL=https://tu-backend.onrender.com
// 10.0.2.2 = tu PC visto desde el emulador de Android.
// En un celular real en la misma WiFi usa la IP de tu PC (ej: http://192.168.1.20:3000).
const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:3000');
