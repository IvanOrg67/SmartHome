import 'dart:async';
import 'package:flutter/material.dart';
import '../services/esp32_service.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

/// Pantalla principal del hogar inteligente
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Esp32Service _esp32 = Esp32Service();
  
  // Estados de conexión
  bool isConnected = false;
  bool isLoading = true;
  
  // Estados de dispositivos
  bool isDoorOpen = false;
  bool isWindow1Open = false;
  bool isWindow2Open = false;
  bool relayOn = false;
  
  // Estados de lluvia
  bool isRaining = false;
  bool buzzerEnabled = true;
  int rainSensorValue = 0;
  
  // Loading states individuales
  bool isDoorLoading = false;
  bool isWindow1Loading = false;
  bool isWindow2Loading = false;
  bool isBuzzerLoading = false;
  bool isRelayLoading = false;
  
  Timer? _updateTimer;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  Future<void> _initialize() async {
    await _refreshStatus();
    // Actualizar cada 5 segundos
    _updateTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _refreshStatus(showLoading: false),
    );
  }

  Future<void> _refreshStatus({bool showLoading = true}) async {
    if (showLoading) {
      setState(() => isLoading = true);
    }

    print('🔄 Actualizando estado del sistema...');
    final status = await _esp32.getStatus();
    
    if (mounted) {
      setState(() {
        isConnected = status != null;
        isLoading = false;
        
        if (status != null) {
          print('✅ Estado actualizado correctamente');
          isDoorOpen = status['doorOpen'] ?? false;
          isWindow1Open = status['window1Open'] ?? false;
          isWindow2Open = status['window2Open'] ?? false;
          relayOn = status['relayOn'] ?? false;
          isRaining = status['isRaining'] ?? false;
          buzzerEnabled = status['buzzerEnabled'] ?? true;
          rainSensorValue = status['rainSensorValue'] ?? 0;
        } else {
          print('❌ No se pudo obtener el estado');
        }
      });
    }
  }

  Future<void> _toggleDoor() async {
    if (!isConnected || isDoorLoading) return;
    
    setState(() => isDoorLoading = true);
    
    final success = await _esp32.controlDoor(open: !isDoorOpen);
    
    if (success) {
      setState(() => isDoorOpen = !isDoorOpen);
    } else {
      _showError('Error al controlar la puerta');
    }
    
    setState(() => isDoorLoading = false);
  }

  Future<void> _toggleWindow1() async {
    if (!isConnected || isWindow1Loading) return;
    
    setState(() => isWindow1Loading = true);
    
    final success = await _esp32.controlWindow1(open: !isWindow1Open);
    
    if (success) {
      setState(() => isWindow1Open = !isWindow1Open);
    } else {
      _showError('Error al controlar ventana 1');
    }
    
    setState(() => isWindow1Loading = false);
  }

  Future<void> _toggleWindow2() async {
    if (!isConnected || isWindow2Loading) return;
    
    setState(() => isWindow2Loading = true);
    
    final success = await _esp32.controlWindow2(open: !isWindow2Open);
    
    if (success) {
      setState(() => isWindow2Open = !isWindow2Open);
    } else {
      _showError('Error al controlar ventana 2');
    }
    
    setState(() => isWindow2Loading = false);
  }

  Future<void> _toggleBuzzer() async {
    if (!isConnected || isBuzzerLoading) return;
    setState(() => isBuzzerLoading = true);
    final success = await _esp32.controlBuzzer(enable: !buzzerEnabled);
    if (success) {
      setState(() => buzzerEnabled = !buzzerEnabled);
    } else {
      _showError('Error al controlar alarma');
    }
    setState(() => isBuzzerLoading = false);
  }

  Future<void> _toggleRelay() async {
    if (!isConnected || isRelayLoading) return;
    setState(() => isRelayLoading = true);
    final success = await _esp32.controlRelay(turnOn: !relayOn);
    if (success) {
      setState(() => relayOn = !relayOn);
    } else {
      _showError('Error al controlar el foco');
    }
    setState(() => isRelayLoading = false);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _refreshStatus,
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: _buildHeader()),
                    SliverToBoxAdapter(child: _buildRainSection()),
                    SliverToBoxAdapter(child: _buildControlsSection()),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Smart Home',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Control de luces, puerta y clima',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          ConnectionBadge(
            isConnected: isConnected,
            onTap: _refreshStatus,
          ),
        ],
      ),
    );
  }

  Widget _buildRainSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isRaining 
                ? [Colors.blue.shade400, Colors.blue.shade600]
                : [Colors.grey.shade300, Colors.grey.shade400],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: isRaining ? Colors.blue.withOpacity(0.3) : Colors.grey.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  isRaining ? Icons.water_drop : Icons.wb_sunny,
                  color: Colors.white,
                  size: 40,
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRaining ? 'Lluvia detectada' : 'Sin lluvia',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Sensor: $rainSensorValue',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  isRaining 
                      ? (buzzerEnabled ? Icons.volume_up : Icons.volume_off)
                      : Icons.sensors,
                  color: Colors.white,
                  size: 30,
                ),
              ],
            ),
            const SizedBox(height: 15),
            const Divider(color: Colors.white24, thickness: 1),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isRaining && !isBuzzerLoading ? _toggleBuzzer : null,
                icon: Icon(
                  buzzerEnabled ? Icons.volume_off : Icons.volume_up,
                  color: isRaining ? Colors.blue.shade600 : Colors.grey.shade400,
                ),
                label: Text(
                  isRaining
                      ? (buzzerEnabled ? 'Silenciar alarma' : 'Activar alarma')
                      : 'Alarma desactivada',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isRaining ? Colors.blue.shade600 : Colors.grey.shade400,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                  disabledBackgroundColor: Colors.white.withOpacity(0.7),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsSection() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Controles',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.1,
            children: [
              // Puerta
              DeviceCard(
                title: 'Puerta',
                status: isDoorOpen ? 'Abierta' : 'Cerrada',
                icon: isDoorOpen ? Icons.lock_open : Icons.lock,
                color: AppColors.door,
                isActive: isDoorOpen,
                isLoading: isDoorLoading,
                onTap: _toggleDoor,
              ),
              // Ventana 1
              DeviceCard(
                title: 'Ventana 1',
                status: isWindow1Open ? 'Abierta' : 'Cerrada',
                icon: isWindow1Open ? Icons.window : Icons.window_outlined,
                color: Colors.blue.shade400,
                isActive: isWindow1Open,
                isLoading: isWindow1Loading,
                onTap: _toggleWindow1,
              ),
              // Ventana 2
              DeviceCard(
                title: 'Ventana 2',
                status: isWindow2Open ? 'Abierta' : 'Cerrada',
                icon: isWindow2Open ? Icons.window : Icons.window_outlined,
                color: Colors.cyan.shade400,
                isActive: isWindow2Open,
                isLoading: isWindow2Loading,
                onTap: _toggleWindow2,
              ),
              // Foco (Relé)
              DeviceCard(
                title: 'Foco',
                status: relayOn ? 'Encendido' : 'Apagado',
                icon: relayOn ? Icons.wb_incandescent : Icons.wb_incandescent_outlined,
                color: Colors.yellow.shade700,
                isActive: relayOn,
                isLoading: isRelayLoading,
                onTap: _toggleRelay,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
