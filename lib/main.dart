import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'dart:convert';
import 'dart:html' as html;

void main() {
  runApp(const MyApp());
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

class IoTControlPage extends StatefulWidget {
  const IoTControlPage({super.key});

  @override
  State<IoTControlPage> createState() => _IoTControlPageState();
}

class _IoTControlPageState extends State<IoTControlPage> {
  bool _lightState = false;
  bool _fanState = false;
  bool _deviceOnline = false;
  double _temperature = 25.0;
  double _humidity = 60.0;
  int _gasLevel = 1200;
  int _ledR = 0;
  int _ledG = 0;
  int _ledB = 0;
  List<String> _alerts = [];
  List<String> _logs = [];
  
  html.WebSocket? _webSocket;
  Timer? _timer;
  Timer? _alertTimer;
  Timer? _reconnectTimer;

  @override
  void initState() {
    super.initState();
    _connectToMQTT();
    _startFallbackSimulation();
  }

  void _connectToMQTT() {
    try {
      _addLog('🔄 Attempting to connect to MQTT WebSocket...');
      _webSocket = html.WebSocket('ws://localhost:9001');
      
      _webSocket!.onOpen.listen((e) {
        _addLog('✅ Connected to MQTT WebSocket: ws://localhost:9001');
        setState(() {
          _deviceOnline = true;
        });
      });
      
      _webSocket!.onMessage.listen((e) {
        try {
          final data = json.decode(e.data);
          _addLog('📥 Received MQTT: ${data['topic']}');
          
          if (data['topic'] == 'iot/sensors') {
            setState(() {
              _temperature = (data['temperature'] ?? _temperature).toDouble();
              _humidity = (data['humidity'] ?? _humidity).toDouble();
              _gasLevel = (data['gas_raw'] ?? _gasLevel).toInt();
            });
          } else if (data['topic'] == 'iot/alerts') {
            _addAlert('🚨 ${data['message']}');
          }
        } catch (e) {
          _addLog('❌ Error parsing MQTT message: $e');
        }
      });
      
      _webSocket!.onClose.listen((e) {
        _addLog('❌ MQTT WebSocket disconnected');
        setState(() {
          _deviceOnline = false;
        });
        // Auto reconnect after 3 seconds
        _reconnectTimer = Timer(const Duration(seconds: 3), _connectToMQTT);
      });
      
      _webSocket!.onError.listen((e) {
        _addLog('❌ MQTT WebSocket error: $e');
        setState(() {
          _deviceOnline = false;
        });
      });
    } catch (e) {
      _addLog('❌ Failed to connect to MQTT: $e');
      setState(() {
        _deviceOnline = false;
      });
      // Retry after 5 seconds
      _reconnectTimer = Timer(const Duration(seconds: 5), _connectToMQTT);
    }
  }

  void _startFallbackSimulation() {
    // Fallback simulation when not connected to MQTT
    _timer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!_deviceOnline) {
        setState(() {
          _temperature = 20 + Random().nextDouble() * 20;
          _humidity = 40 + Random().nextDouble() * 40;
          _gasLevel = 1000 + Random().nextInt(1000);
        });
      }
    });
    
    // Simulate occasional alerts
    _alertTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      if (Random().nextDouble() < 0.2) { // 20% chance
        if (_temperature > 35) {
          _addAlert('🔥 HIGH TEMPERATURE ALERT: ${_temperature.toStringAsFixed(1)}°C');
        } else if (_gasLevel > 1800) {
          _addAlert('☠️ GAS LEAK ALERT: Level $_gasLevel');
        }
      }
    });
  }

  void _addAlert(String alert) {
    setState(() {
      _alerts.insert(0, '[${DateTime.now().toString().substring(11, 19)}] $alert');
      if (_alerts.length > 10) _alerts.removeLast();
    });
  }

  void _addLog(String log) {
    setState(() {
      _logs.insert(0, '[${DateTime.now().toString().substring(11, 19)}] $log');
      if (_logs.length > 20) _logs.removeLast();
    });
    print(log);
  }

  void _sendMQTTCommand(String topic, Map<String, dynamic> payload) {
    if (_webSocket?.readyState == html.WebSocket.OPEN) {
      final command = {
        'topic': topic,
        'payload': payload,
        'timestamp': DateTime.now().millisecondsSinceEpoch
      };
      _webSocket!.send(json.encode(command));
      _addLog('📤 Sent MQTT: $topic = ${json.encode(payload)}');
    } else {
      _addLog('❌ Cannot send MQTT command - not connected');
    }
  }

  void _toggleLight() {
    final newState = !_lightState;
    _sendMQTTCommand('iot/light', {'state': newState});
    
    setState(() {
      _lightState = newState;
    });
    
    _addLog('💡 Light ${newState ? "ON" : "OFF"} ${_deviceOnline ? "(sent to MQTT)" : "(local only)"}');
  }

  void _toggleFan() {
    final newState = !_fanState;
    _sendMQTTCommand('iot/fan', {'state': newState});
    
    setState(() {
      _fanState = newState;
    });
    
    _addLog('🌀 Fan ${newState ? "ON" : "OFF"} ${_deviceOnline ? "(sent to MQTT)" : "(local only)"}');
  }

  void _setLedRGB(int r, int g, int b) {
    _sendMQTTCommand('iot/led', {'r': r, 'g': g, 'b': b});
    
    setState(() {
      _ledR = r;
      _ledG = g;
      _ledB = b;
    });
    
    _addLog('🎨 LED RGB: ($r, $g, $b) ${_deviceOnline ? "(sent to MQTT)" : "(local only)"}');
  }

  void _simulateOffline() {
    setState(() {
      _deviceOnline = false;
    });
    _addLog('🔌 Simulating offline mode...');
    Timer(const Duration(seconds: 3), () {
      _connectToMQTT();
    });
  }

  void _reconnectMQTT() {
    _addLog('🔄 Manual reconnection requested...');
    _connectToMQTT();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _alertTimer?.cancel();
    _reconnectTimer?.cancel();
    _webSocket?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('🏠 IoT Control Demo'),
        actions: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: _deviceOnline ? Colors.green : Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
              Text(
                _deviceOnline ? 'Online' : 'Offline',
                style: TextStyle(
                  color: _deviceOnline ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 16),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Demo Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _deviceOnline 
                    ? [Colors.blue, Colors.purple] 
                    : [Colors.orange, Colors.red]
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    _deviceOnline ? Icons.wifi : Icons.wifi_off, 
                    color: Colors.white, 
                    size: 24
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _deviceOnline 
                        ? '🎯 MQTT CONNECTED - Real-time Control'
                        : '⚠️ MQTT DISCONNECTED - Simulation Mode',
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    onPressed: _reconnectMQTT,
                    icon: const Icon(Icons.refresh, color: Colors.white),
                    tooltip: 'Reconnect',
                  ),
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
                        Expanded(child: _buildSensorTile('🌡️', 'Temperature', '${_temperature.toStringAsFixed(1)}°C', Colors.red)),
                        const SizedBox(width: 8),
                        Expanded(child: _buildSensorTile('💧', 'Humidity', '${_humidity.toStringAsFixed(1)}%', Colors.blue)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _buildSensorTile('💨', 'Gas Level', '$_gasLevel', 
                      _gasLevel > 1800 ? Colors.red : 
                      _gasLevel > 1500 ? Colors.orange : Colors.green),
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
                        ElevatedButton.icon(
                          onPressed: _simulateOffline,
                          icon: const Icon(Icons.wifi_off, size: 16),
                          label: const Text('Test Offline'),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                        ),
                      ],
                    ),
                    const Divider(),
                    
                    SwitchListTile(
                      title: const Text('💡 Light'),
                      subtitle: Text('Status: ${_lightState ? "ON" : "OFF"}'),
                      value: _lightState,
                      onChanged: (value) => _toggleLight(),
                      secondary: Icon(
                        _lightState ? Icons.lightbulb : Icons.lightbulb_outline,
                        color: _lightState ? Colors.yellow : Colors.grey,
                      ),
                    ),
                    
                    SwitchListTile(
                      title: const Text('🌀 Fan'),
                      subtitle: Text('Status: ${_fanState ? "ON" : "OFF"}'),
                      value: _fanState,
                      onChanged: (value) => _toggleFan(),
                      secondary: Icon(
                        Icons.air,
                        color: _fanState ? Colors.blue : Colors.grey,
                      ),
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
                    
                    Text('🔴 Red: $_ledR'),
                    Slider(
                      value: _ledR.toDouble(),
                      min: 0, max: 255, divisions: 255,
                      activeColor: Colors.red,
                      onChanged: (value) => _setLedRGB(value.round(), _ledG, _ledB),
                    ),
                    
                    Text('🟢 Green: $_ledG'),
                    Slider(
                      value: _ledG.toDouble(),
                      min: 0, max: 255, divisions: 255,
                      activeColor: Colors.green,
                      onChanged: (value) => _setLedRGB(_ledR, value.round(), _ledB),
                    ),
                    
                    Text('🔵 Blue: $_ledB'),
                    Slider(
                      value: _ledB.toDouble(),
                      min: 0, max: 255, divisions: 255,
                      activeColor: Colors.blue,
                      onChanged: (value) => _setLedRGB(_ledR, _ledG, value.round()),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    Container(
                      height: 50,
                      decoration: BoxDecoration(
                        color: Color.fromRGBO(_ledR, _ledG, _ledB, 1),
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
                        _buildColorButton('Red', 255, 0, 0, Colors.red),
                        _buildColorButton('Green', 0, 255, 0, Colors.green),
                        _buildColorButton('Blue', 0, 0, 255, Colors.blue),
                        _buildColorButton('Off', 0, 0, 0, Colors.grey),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // MQTT Logs
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('📡 MQTT Communication Log', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const Divider(),
                    SizedBox(
                      height: 200,
                      child: ListView.builder(
                        itemCount: _logs.length,
                        itemBuilder: (context, index) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 2),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _logs[index].contains('✅') ? Colors.green.shade50 :
                                     _logs[index].contains('📤') ? Colors.blue.shade50 :
                                     _logs[index].contains('❌') ? Colors.red.shade50 :
                                     Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              _logs[index],
                              style: TextStyle(fontSize: 11, fontFamily: 'monospace'),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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

  Widget _buildColorButton(String name, int r, int g, int b, Color color) {
    return ElevatedButton(
      onPressed: () => _setLedRGB(r, g, b),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size(50, 30),
      ),
      child: Text(name, style: const TextStyle(fontSize: 10)),
    );
  }
}