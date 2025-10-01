// Telegram Bot Bridge for IoT Demo (REAL FORWARD)
const express = require('express');
const axios = require('axios');
const app = express();
const PORT = 4000;

// ===================== CONFIG =====================
const TELEGRAM_BOT_TOKEN = "xxx"; // token
const TELEGRAM_CHAT_ID   = "5117043343";  
// ==================================================

app.use(express.json());

// Endpoint để ESP32 gọi
app.post('/sendAlert', async (req, res) => {
    const { text } = req.body;

    console.log('🤖 TELEGRAM BOT ALERT (FORWARDED):');
    console.log('├── Chat ID:', TELEGRAM_CHAT_ID);
    console.log('├── Message:', text);
    console.log('└── Time:', new Date().toLocaleString());
    console.log('');

    try {
        // Gửi đến Telegram 
        const tgRes = await axios.post(
            `https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage`,
            { chat_id: TELEGRAM_CHAT_ID, text }
        );

        // Trả response cho ESP32
        res.json(tgRes.data);
    } catch (err) {
        console.error("❌ Lỗi gửi Telegram:", err.message);
        res.status(500).json({ ok: false, error: err.message });
    }
});

// Health check endpoint
app.get('/health', (req, res) => {
    res.json({ status: 'OK', service: 'Telegram Bot Bridge (REAL)' });
});

app.listen(PORT, () => {
    console.log('🤖 Telegram Bot Bridge (REAL) started on http://localhost:' + PORT);
    console.log('📱 Ready to forward alerts to Telegram!');
    console.log('');
});
