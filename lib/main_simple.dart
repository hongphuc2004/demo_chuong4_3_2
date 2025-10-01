import 'package:flutter/material.dart';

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

class IoTControlPage extends StatelessWidget {
  const IoTControlPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('🏠 IoT Control Demo'),
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Demo Banner
            Card(
              elevation: 4,
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Icon(Icons.science, color: Colors.blue, size: 24),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '🎯 IoT Control Demo - Ready!',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Icon(Icons.wifi, color: Colors.green, size: 20),
                  ],
                ),
              ),
            ),
            
            SizedBox(height: 16),
            
            // Status Card
            Card(
              elevation: 4,
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text('✅ App Loading Successfully!', 
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green)),
                    SizedBox(height: 8),
                    Text('IoT Control System is ready for full implementation.'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}