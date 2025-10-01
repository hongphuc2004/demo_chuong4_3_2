// IoT Alert System with Telegram Integration
const WebSocket = require('ws');

// Configuration
const MQTT_WS_URL = 'ws://localhost:9001';
const TELEGRAM_BOT_TOKEN = 'demo123:ABC-DEF1234ghIkl-zyx57W2v1u123ew11';
const TELEGRAM_CHAT_ID = '123456789';
const TELEGRAM_API_URL = 'http://localhost:4000'; // Local simulator

// Alert thresholds
const TEMP_HIGH_C = 35.0;
const GAS_HIGH = 1800;
const ALERT_COOLDOWN_MS = 10000; // 10 seconds for demo

let lastTempAlert = 0;
let lastGasAlert = 0;
let tempHighStreak = 0;
let gasHighStreak = 0;
const STREAK_NEEDED = 3; // Reduced for demo

console.log('🚨 IoT Alert System Starting...');
console.log('📡 Connecting to MQTT WebSocket:', MQTT_WS_URL);
console.log('🤖 Telegram API:', TELEGRAM_API_URL);
console.log('');

// Connect to MQTT WebSocket
const ws = new WebSocket(MQTT_WS_URL);

ws.on('open', () => {
    console.log('✅ Connected to MQTT WebSocket');
    // Subscribe to sensor data
    ws.send(JSON.stringify({ type: 'subscribe', topic: 'lab/room1/sensor/state' }));
    ws.send(JSON.stringify({ type: 'subscribe', topic: 'lab/room1/sys/online' }));
});

ws.on('message', (data) => {
    try {
        const message = JSON.parse(data.toString());
        
        if (message.topic === 'lab/room1/sensor/state') {
            checkSensorAlerts(message.payload);
        } else if (message.topic === 'lab/room1/sys/online') {
            checkOnlineStatus(message.payload);
        }
    } catch (error) {
        console.error('❌ Error parsing message:', error);
    }
});

ws.on('close', () => {
    console.log('❌ Disconnected from MQTT WebSocket');
    // Auto-reconnect after 5 seconds
    setTimeout(() => {
        console.log('🔄 Attempting to reconnect...');
        // In production, you would recreate the WebSocket connection here
    }, 5000);
});

// Check sensor data for alerts
function checkSensorAlerts(data) {
    const now = Date.now();
    const { temp_c, gas } = data;
    
    // Temperature alert
    if (temp_c >= TEMP_HIGH_C) {
        tempHighStreak++;
        console.log(`🌡️ High temperature detected: ${temp_c}°C (streak: ${tempHighStreak}/${STREAK_NEEDED})`);
        
        if (tempHighStreak >= STREAK_NEEDED && (now - lastTempAlert) >= ALERT_COOLDOWN_MS) {
            sendTelegramAlert('🔥 HIGH TEMPERATURE ALERT', `Temperature: ${temp_c}°C\nThreshold exceeded for ${STREAK_NEEDED} consecutive readings!`);
            lastTempAlert = now;
            tempHighStreak = 0;
        }
    } else {
        if (tempHighStreak > 0) {
            console.log(`🌡️ Temperature normalized: ${temp_c}°C`);
        }
        tempHighStreak = 0;
    }
    
    // Gas alert
    if (gas >= GAS_HIGH) {
        gasHighStreak++;
        console.log(`💨 High gas level detected: ${gas} (streak: ${gasHighStreak}/${STREAK_NEEDED})`);
        
        if (gasHighStreak >= STREAK_NEEDED && (now - lastGasAlert) >= ALERT_COOLDOWN_MS) {
            sendTelegramAlert('☠️ GAS LEAK ALERT', `Gas Level: ${gas}\nDangerous gas concentration detected!\nEvacuate immediately!`);
            lastGasAlert = now;
            gasHighStreak = 0;
        }
    } else {
        if (gasHighStreak > 0) {
            console.log(`💨 Gas level normalized: ${gas}`);
        }
        gasHighStreak = 0;
    }
}

// Check device online status
function checkOnlineStatus(data) {
    if (data.online === false) {
        sendTelegramAlert('🛑 DEVICE OFFLINE', 'IoT device has gone offline!\nLast Will Testament triggered.');
    } else if (data.online === true) {
        sendTelegramAlert('✅ DEVICE ONLINE', 'IoT device is back online!');
    }
}

// Send alert to Telegram
async function sendTelegramAlert(title, message) {
    const fullMessage = `${title}\n\n${message}\n\n📍 Location: Lab Room 1\n🕐 Time: ${new Date().toLocaleString()}`;
    
    try {
        const response = await fetch(`${TELEGRAM_API_URL}/bot${TELEGRAM_BOT_TOKEN}/sendMessage`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
            },
            body: JSON.stringify({
                chat_id: TELEGRAM_CHAT_ID,
                text: fullMessage,
                parse_mode: 'Markdown'
            })
        });
        
        if (response.ok) {
            console.log(`📤 Telegram alert sent: ${title}`);
        } else {
            console.error('❌ Failed to send Telegram alert:', response.statusText);
        }
    } catch (error) {
        console.error('❌ Error sending Telegram alert:', error.message);
    }
}

// Simulate alerts for demo
function simulateAlerts() {
    setTimeout(() => {
        console.log('🧪 DEMO: Simulating high temperature alert...');
        checkSensorAlerts({ temp_c: 40.5, gas: 1200 });
        checkSensorAlerts({ temp_c: 41.2, gas: 1200 });
        checkSensorAlerts({ temp_c: 42.0, gas: 1200 });
    }, 10000);
    
    setTimeout(() => {
        console.log('🧪 DEMO: Simulating gas leak alert...');
        checkSensorAlerts({ temp_c: 25.0, gas: 1900 });
        checkSensorAlerts({ temp_c: 25.0, gas: 1950 });
        checkSensorAlerts({ temp_c: 25.0, gas: 2000 });
    }, 20000);
    
    setTimeout(() => {
        console.log('🧪 DEMO: Simulating device offline...');
        checkOnlineStatus({ online: false });
    }, 30000);
    
    setTimeout(() => {
        console.log('🧪 DEMO: Simulating device back online...');
        checkOnlineStatus({ online: true });
    }, 35000);
}

// Start demo simulation after 5 seconds
setTimeout(simulateAlerts, 5000);

console.log('🎯 Alert System running...');
console.log('🔍 Monitoring thresholds:');
console.log(`├── Temperature: >${TEMP_HIGH_C}°C`);
console.log(`├── Gas Level: >${GAS_HIGH}`);
console.log(`├── Streak Required: ${STREAK_NEEDED}`);
console.log(`└── Cooldown: ${ALERT_COOLDOWN_MS/1000}s`);
console.log('');