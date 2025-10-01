import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'dart:math';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (context) => IoTController(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IoT Control Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const IoTControlPage(),
    );
  }
}

class IoTController extends ChangeNotifier {
  bool _lightState = false;
  bool _fanState = false;
  bool _deviceOnline = true;
  double _temperature = 25.0;
  double _humidity = 60.0;
  int _gasLevel = 1200;
  int _ledR = 0;
  int _ledG = 0;
  int _ledB = 0;
  List<String> _alerts = [];
  
  Timer? _timer;
  Timer? _alertTimer;
  
  bool get lightState => _lightState;
  bool get fanState => _fanState;
  bool get deviceOnline => _deviceOnline;
  double get temperature => _temperature;
  double get humidity => _humidity;
  int get gasLevel => _gasLevel;
  int get ledR => _ledR;
  int get ledG => _ledG;
  int get ledB => _ledB;
  List<String> get alerts => _alerts;

  IoTController() {
    _startSimulation();
  }

  void _startSimulation() {
    // Simulate sensor data updates
    _timer = Timer.periodic(const Duration(seconds: 2), (timer) {
      _temperature = 20 + Random().nextDouble() * 20;
      _humidity = 40 + Random().nextDouble() * 40;
      _gasLevel = 1000 + Random().nextInt(1000);
      notifyListeners();
    });
    
    // Simulate occasional alerts
    _alertTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (Random().nextDouble() < 0.3) { // 30% chance
        if (_temperature > 35) {
          _addAlert('� HIGH TEMPERATURE ALERT: ${_temperature.toStringAsFixed(1)}°C');
        } else if (_gasLevel > 1800) {
          _addAlert('☠️ GAS LEAK ALERT: Level $_gasLevel');
        }
      }
    });
  }

  void _addAlert(String alert) {
    _alerts.insert(0, '[${DateTime.now().toString().substring(11, 19)}] $alert');
    if (_alerts.length > 10) _alerts.removeLast();
    notifyListeners();
  }

  void toggleLight() {
    _lightState = !_lightState;
    print('💡 Light ${_lightState ? "ON" : "OFF"}');
    notifyListeners();
  }

  void toggleFan() {
    _fanState = !_fanState;
    print('🌀 Fan ${_fanState ? "ON" : "OFF"}');
    notifyListeners();
  }

  void setLedRGB(int r, int g, int b) {
    _ledR = r;
    _ledG = g;
    _ledB = b;
    print('🎨 LED RGB: ($r, $g, $b)');
    notifyListeners();
  }

  void simulateOffline() {
    _deviceOnline = false;
    notifyListeners();
    Timer(const Duration(seconds: 3), () {
      _deviceOnline = true;
      notifyListeners();
    });
  }

  void reconnectMQTT() {
    _deviceOnline = false;
    notifyListeners();
    Timer(const Duration(seconds: 1), () {
      _deviceOnline = true;
      _addAlert('📡 Reconnected to MQTT');
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _alertTimer?.cancel();
    super.dispose();
  }
}

class IoTControlPage extends StatelessWidget {
  const IoTControlPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('🏠 IoT Control Demo'),
        actions: [
          Consumer<IoTController>(
            builder: (context, controller, child) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: controller.deviceOnline ? Colors.green : Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Text(
                    controller.deviceOnline ? 'Online' : 'Offline',
                    style: TextStyle(
                      color: controller.deviceOnline ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
              );
            },
          ),
        ],
      ),
      body: Consumer<IoTController>(
        builder: (context, controller, child) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Demo Banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Colors.blue, Colors.purple]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.science, color: Colors.white, size: 24),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '🎯 DEMO MODE - Real-time IoT Control',
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Icon(Icons.wifi, color: Colors.white, size: 20),
                    ],
                  ),
                ),
                
                const SizedBox(height: 16),

                // Sensor Data
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('📊 Sensor Readings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const Divider(),
                        Row(
                          children: [
                            Expanded(child: _buildSensorTile('🌡️', 'Temperature', '${controller.temperature.toStringAsFixed(1)}°C', Colors.red)),
                            const SizedBox(width: 8),
                            Expanded(child: _buildSensorTile('💧', 'Humidity', '${controller.humidity.toStringAsFixed(1)}%', Colors.blue)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _buildSensorTile('💨', 'Gas Level', '${controller.gasLevel}', 
          controller.gasLevel > 1800 ? Colors.red : 
          controller.gasLevel > 1500 ? Colors.orange : Colors.green),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Alerts Section
                if (controller.alerts.isNotEmpty)
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('🚨 Recent Alerts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const Divider(),
                          SizedBox(
                            height: 120,
                            child: ListView.builder(
                              itemCount: controller.alerts.length,
                              itemBuilder: (context, index) {
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 4),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: Colors.red.shade200),
                                  ),
                                  child: Text(
                                    controller.alerts[index],
                                    style: TextStyle(fontSize: 12, color: Colors.red.shade700),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                
                const SizedBox(height: 16),
                
                // Device Controls
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text('🎛️ Device Controls', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const Spacer(),
                            IconButton(
                              onPressed: () => controller.reconnectMQTT(),
                              icon: Icon(Icons.refresh, color: controller.deviceOnline ? Colors.green : Colors.red),
                              tooltip: 'Reconnect to MQTT',
                            ),
                            ElevatedButton.icon(
                              onPressed: controller.simulateOffline,
                              icon: const Icon(Icons.wifi_off, size: 16),
                              label: const Text('Test Offline'),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                            ),
                          ],
                        ),
                        const Divider(),
                        
                        SwitchListTile(
                          title: const Text('💡 Light'),
                          subtitle: Text('Status: ${controller.lightState ? "ON" : "OFF"}'),
                          value: controller.lightState,
                          onChanged: (value) => controller.toggleLight(),
                          secondary: Icon(
                            controller.lightState ? Icons.lightbulb : Icons.lightbulb_outline,
                            color: controller.lightState ? Colors.yellow : Colors.grey,
                          ),
                        ),
                        
                        SwitchListTile(
                          title: const Text('🌀 Fan'),
                          subtitle: Text('Status: ${controller.fanState ? "ON" : "OFF"}'),
                          value: controller.fanState,
                          onChanged: (value) => controller.toggleFan(),
                          secondary: Icon(
                            Icons.air,
                            color: controller.fanState ? Colors.blue : Colors.grey,
                          ),
                        ),
                        
                        const Divider(),
                        
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: controller.toggleLight,
                                icon: const Icon(Icons.lightbulb),
                                label: const Text('Toggle Light'),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: controller.toggleFan,
                                icon: const Icon(Icons.air),
                                label: const Text('Toggle Fan'),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // LED RGB Control
                Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('🎨 LED RGB Control', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const Divider(),
                        
                        Text('🔴 Red: ${controller.ledR}'),
                        Slider(
                          value: controller.ledR.toDouble(),
                          min: 0, max: 255, divisions: 255,
                          activeColor: Colors.red,
                          onChanged: (value) => controller.setLedRGB(value.round(), controller.ledG, controller.ledB),
                        ),
                        
                        Text('🟢 Green: ${controller.ledG}'),
                        Slider(
                          value: controller.ledG.toDouble(),
                          min: 0, max: 255, divisions: 255,
                          activeColor: Colors.green,
                          onChanged: (value) => controller.setLedRGB(controller.ledR, value.round(), controller.ledB),
                        ),
                        
                        Text('🔵 Blue: ${controller.ledB}'),
                        Slider(
                          value: controller.ledB.toDouble(),
                          min: 0, max: 255, divisions: 255,
                          activeColor: Colors.blue,
                          onChanged: (value) => controller.setLedRGB(controller.ledR, controller.ledG, value.round()),
                        ),
                        
                        const SizedBox(height: 16),
                        
                        Container(
                          height: 50,
                          decoration: BoxDecoration(
                            color: Color.fromRGBO(controller.ledR, controller.ledG, controller.ledB, 1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey),
                          ),
                          child: const Center(
                            child: Text(
                              '✨ LED Color Preview',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, shadows: [Shadow(color: Colors.black, blurRadius: 2)]),
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 12),
                        
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildColorButton(controller, 'Red', 255, 0, 0, Colors.red),
                            _buildColorButton(controller, 'Green', 0, 255, 0, Colors.green),
                            _buildColorButton(controller, 'Blue', 0, 0, 255, Colors.blue),
                            _buildColorButton(controller, 'Off', 0, 0, 0, Colors.grey),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Connection Info Footer
                Card(
                  elevation: 2,
                  color: Colors.grey.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      children: [
                        Icon(
                          controller.deviceOnline ? Icons.cloud_done : Icons.cloud_off,
                          color: controller.deviceOnline ? Colors.green : Colors.red,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          controller.deviceOnline 
                            ? '📡 Connected to IoT System (Simulation Mode)'
                            : '❌ Disconnected from IoT System',
                          style: TextStyle(
                            fontSize: 12,
                            color: controller.deviceOnline ? Colors.green.shade700 : Colors.red.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSensorTile(String icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _buildColorButton(IoTController controller, String name, int r, int g, int b, Color color) {
    return ElevatedButton(
      onPressed: () => controller.setLedRGB(r, g, b),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size(50, 30),
      ),
      child: Text(name, style: const TextStyle(fontSize: 10)),
    );
  }
}