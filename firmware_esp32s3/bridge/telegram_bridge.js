const mqtt = require('mqtt');
const axios = require('axios');
const fs = require('fs');

// ==== CONFIG ====
const TELEGRAM_TOKEN = "8318555509:AAHx-xLTsBCqJbCxBdmQ5IzKFgfuTB4mKWA";
const CHAT_ID = "5117043343"; // chat_id lấy từ getUpdates
const MQTT_BROKER = "mqtt://localhost:1883"; // broker của bạn
const EVENT_LOG = "events.log.json";

// ==== MQTT ====
const client = mqtt.connect(MQTT_BROKER);

client.on('connect', () => {
    console.log("📡 MQTT connected");
    client.subscribe("iot/sensor");
});

// ==== HANDLE MESSAGE ====
client.on('message', (topic, message) => {
    const data = JSON.parse(message.toString());
    console.log("📥 Data received:", data);

    // Lưu log
    logEvent(data);

    // Kiểm tra alert
    if (data.temp > 30) {
        sendTelegram("⚠️ Cảnh báo nhiệt độ cao: " + data.temp + "°C");
    }
    if (data.gas > 400) {
        sendTelegram("💨 Rò rỉ gas phát hiện! Giá trị: " + data.gas);
    }
    if (data.status === "offline") {
        sendTelegram("❌ Thiết bị OFFLINE!");
    }
    if (data.status === "online") {
        sendTelegram("✅ Thiết bị ONLINE!");
    }
});

// ==== SEND TELEGRAM ====
async function sendTelegram(text) {
    try {
        await axios.post(`https://api.telegram.org/bot${TELEGRAM_TOKEN}/sendMessage`, {
            chat_id: CHAT_ID,
            text: text
        });
        console.log("📤 Telegram sent:", text);
    } catch (err) {
        console.error("❌ Telegram error:", err.message);
    }
}

// ==== SAVE EVENT LOG ====
function logEvent(event) {
    let logs = [];
    if (fs.existsSync(EVENT_LOG)) {
        logs = JSON.parse(fs.readFileSync(EVENT_LOG));
    }
    event.time = new Date().toISOString();
    logs.push(event);
    fs.writeFileSync(EVENT_LOG, JSON.stringify(logs, null, 2));
}
