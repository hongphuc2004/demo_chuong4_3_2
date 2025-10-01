// Telegram Alert Simulator for IoT Demo
const express = require('express');
const app = express();
const PORT = 4000;

app.use(express.json());

// Simulate Telegram Bot API
app.post('/bot:token/sendMessage', (req, res) => {
    const { chat_id, text } = req.body;
    
    console.log('🤖 TELEGRAM BOT ALERT:');
    console.log('├── Chat ID:', chat_id);
    console.log('├── Message:', text);
    console.log('└── Time:', new Date().toLocaleString());
    console.log('');
    
    // Simulate successful response
    res.json({
        ok: true,
        result: {
            message_id: Math.floor(Math.random() * 1000000),
            from: {
                id: 123456789,
                is_bot: true,
                first_name: "IoT Alert Bot",
                username: "iot_demo_bot"
            },
            chat: {
                id: parseInt(chat_id),
                type: "private"
            },
            date: Math.floor(Date.now() / 1000),
            text: text
        }
    });
});

// Health check endpoint
app.get('/health', (req, res) => {
    res.json({ status: 'OK', service: 'Telegram Bot Simulator' });
});

app.listen(PORT, () => {
    console.log('🤖 Telegram Bot Simulator started on http://localhost:' + PORT);
    console.log('📱 Ready to receive alert notifications!');
    console.log('');
});