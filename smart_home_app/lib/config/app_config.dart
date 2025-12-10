/// Configuración global de la aplicación Smart Home
class AppConfig {
  static const String appName = 'Smart Home';
  
  // ⚠️ CONFIGURA LA IP DE TU ESP32 AQUÍ
  static const String esp32Ip = '192.168.1.26';
  static const int esp32Port = 80;
  
  // Endpoints HTTP
  static const String endpointStatus = '/status';
  static const String endpointDoor = '/door';
  static const String endpointWindow1 = '/window1';
  static const String endpointWindow2 = '/window2';
  static const String endpointBuzzer = '/buzzer';
  static const String endpointRelay = '/relay';
  
  // Tiempos
  static const int connectionTimeout = 5;
  static const int sensorUpdateInterval = 5;
}
