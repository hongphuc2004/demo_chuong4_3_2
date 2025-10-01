const WebSocket = require('ws');

// Simple MQTT broker simulation using WebSocket
const wss = new WebSocket.Server({ port: 9001 });
const clients = new Map();

// Device state storage
let deviceState = {
    light: false,
    fan: false,
    led: { r: 0, g: 0, b: 0 }
};

console.log('🚀 Mock MQTT WebSocket broker running on ws://localhost:9001');

wss.on('connection', (ws) => {
    const clientId = 'client_' + Date.now();
    clients.set(clientId, { ws, subscriptions: [] });
    
    console.log(`📱 Client ${clientId} connected`);
    
    ws.on('message', (data) => {
        try {
            const message = JSON.parse(data.toString());
            console.log('📨 Received:', message);
            
            // Handle device commands from Flutter app
            if (message.topic) {
                handleDeviceCommand(message.topic, message.payload, clientId);
            }
            
            if (message.type === 'subscribe') {
                const client = clients.get(clientId);
                if (client) {
                    client.subscriptions.push(message.topic);
                    console.log(`✅ ${clientId} subscribed to ${message.topic}`);
                }
            }
        } catch (e) {
            console.log('⚠️ Invalid message format:', e.message);
        }
    });
    
    ws.on('close', () => {
        clients.delete(clientId);
        console.log(`❌ Client ${clientId} disconnected`);
    });
});

function handleDeviceCommand(topic, payload, clientId) {
    console.log(`🎛️ Device Command: ${topic} =`, payload);
    
    switch (topic) {
        case 'iot/light':
            deviceState.light = payload.state;
            console.log(`💡 Light ${deviceState.light ? 'ON' : 'OFF'} (from ${clientId})`);
            broadcastDeviceState();
            break;
            
        case 'iot/fan':
            deviceState.fan = payload.state;
            console.log(`🌀 Fan ${deviceState.fan ? 'ON' : 'OFF'} (from ${clientId})`);
            broadcastDeviceState();
            break;
            
        case 'iot/led':
            deviceState.led = { r: payload.r || 0, g: payload.g || 0, b: payload.b || 0 };
            console.log(`🎨 LED RGB: (${deviceState.led.r}, ${deviceState.led.g}, ${deviceState.led.b}) (from ${clientId})`);
            broadcastDeviceState();
            break;
            
        default:
            console.log(`❓ Unknown command topic: ${topic}`);
    }
}

function broadcastDeviceState() {
    const controlMessage = {
        topic: 'iot/controls',
        payload: deviceState,
        timestamp: Date.now()
    };
    
    clients.forEach((client, id) => {
        if (client.ws.readyState === WebSocket.OPEN) {
            try {
                client.ws.send(JSON.stringify(controlMessage));
            } catch (e) {
                console.log('❌ Error broadcasting device state to client:', id);
            }
        }
    });
}

// Simulate device data with alerts
setInterval(() => {
    // Generate sensor data with occasional alerts
    const tempBase = 25 + Math.random() * 10;
    const shouldAlertTemp = Math.random() < 0.1; // 10% chance
    const shouldAlertGas = Math.random() < 0.08; // 8% chance
    
    const sensorData = {
        topic: 'lab/room1/sensor/state',
        payload: {
            timestamp: Date.now(),
            temp_c: shouldAlertTemp ? (35 + Math.random() * 10) : tempBase,
            hum_pct: 50 + Math.random() * 30,
            gas: shouldAlertGas ? Math.floor(1800 + Math.random() * 400) : Math.floor(1000 + Math.random() * 600),
            lux: Math.floor(Math.random() * 500)
        }
    };
    
    const deviceStatusData = {
        topic: 'lab/room1/device/state',
        payload: {
            timestamp: Date.now(),
            light: deviceState.light,
            fan: deviceState.fan,
            led: deviceState.led,
            rssi: -30 - Math.floor(Math.random() * 40),
            firmware: 'iot-demo-1.0.0',
            uptime: Math.floor(Date.now() / 1000)
        }
    };
    
    const onlineStatusData = {
        topic: 'lab/room1/sys/online',
        payload: {
            status: 'online',
            device_id: 'esp32_lab_01',
            timestamp: Date.now()
        }
    };
    
    // Log alerts to console
    if (shouldAlertTemp) {
        console.log(`🚨 ALERT: High temperature generated: ${sensorData.payload.temp_c.toFixed(1)}°C`);
    }
    if (shouldAlertGas) {
        console.log(`🚨 ALERT: High gas level generated: ${sensorData.payload.gas}`);
    }
    
    // Broadcast to all clients
    clients.forEach((client, id) => {
        if (client.ws.readyState === WebSocket.OPEN) {
            try {
                client.ws.send(JSON.stringify(sensorData));
                client.ws.send(JSON.stringify(deviceStatusData));
                client.ws.send(JSON.stringify(onlineStatusData));
            } catch (e) {
                console.log('❌ Error sending to client:', id);
            }
        }
    });
}, 2000);

console.log('📊 Simulating sensor data every 2 seconds...');