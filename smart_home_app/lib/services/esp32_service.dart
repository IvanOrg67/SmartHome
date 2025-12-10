import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

/// Servicio para comunicación HTTP con ESP32
class Esp32Service {
  static final Esp32Service _instance = Esp32Service._internal();
  factory Esp32Service() => _instance;
  Esp32Service._internal();

  String get _baseUrl => 'http://${AppConfig.esp32Ip}:${AppConfig.esp32Port}';
  
  bool _isConnected = false;
  bool get isConnected => _isConnected;

  /// Verificar conexión con ESP32
  Future<bool> checkConnection() async {
    try {
      print('🔍 Intentando conectar a: $_baseUrl${AppConfig.endpointStatus}');
      final response = await http
          .get(Uri.parse('$_baseUrl${AppConfig.endpointStatus}'))
          .timeout(Duration(seconds: AppConfig.connectionTimeout));
      _isConnected = response.statusCode == 200;
      print('✅ Conexión exitosa. Status: ${response.statusCode}');
      return _isConnected;
    } catch (e) {
      print('❌ Error de conexión: $e');
      _isConnected = false;
      return false;
    }
  }

  /// Obtener estado completo del sistema
  Future<Map<String, dynamic>?> getStatus() async {
    try {
      print('📡 Solicitando estado: $_baseUrl${AppConfig.endpointStatus}');
      final response = await http
          .get(Uri.parse('$_baseUrl${AppConfig.endpointStatus}'))
          .timeout(Duration(seconds: AppConfig.connectionTimeout));
      
      print('📥 Respuesta recibida. Status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        _isConnected = true;
        final data = jsonDecode(response.body);
        print('✅ Datos: $data');
        return data;
      }
      print('⚠️ Status code inválido: ${response.statusCode}');
      return null;
    } catch (e) {
      print('❌ Error obteniendo estado: $e');
      _isConnected = false;
      return null;
    }
  }

  /// Control de puerta
  Future<bool> controlDoor({required bool open}) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl${AppConfig.endpointDoor}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'action': open ? 'open' : 'close'}),
      ).timeout(Duration(seconds: AppConfig.connectionTimeout));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Control de ventana 1
  Future<bool> controlWindow1({required bool open}) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl${AppConfig.endpointWindow1}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'action': open ? 'open' : 'close'}),
      ).timeout(Duration(seconds: AppConfig.connectionTimeout));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Control de ventana 2
  Future<bool> controlWindow2({required bool open}) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl${AppConfig.endpointWindow2}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'action': open ? 'open' : 'close'}),
      ).timeout(Duration(seconds: AppConfig.connectionTimeout));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Control de alarma de lluvia (buzzer)
  Future<bool> controlBuzzer({required bool enable}) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl${AppConfig.endpointBuzzer}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'action': enable ? 'enable' : 'disable'}),
      ).timeout(Duration(seconds: AppConfig.connectionTimeout));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Control del foco (relé vía Arduino)
  Future<bool> controlRelay({required bool turnOn}) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl${AppConfig.endpointRelay}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'action': turnOn ? 'on' : 'off'}),
      ).timeout(Duration(seconds: AppConfig.connectionTimeout));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
