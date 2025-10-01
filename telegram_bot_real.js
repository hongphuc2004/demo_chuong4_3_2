// telegram_bot_real.js
const TelegramBot = require('node-telegram-bot-api');

// Token thật lấy từ BotFather
const token = 'xxx'; // token

// Khởi tạo bot, bật polling
const bot = new TelegramBot(token, { polling: true });

// Xử lý khi user nhắn /start
bot.onText(/\/start/, (msg) => {
  const chatId = msg.chat.id;
  bot.sendMessage(chatId, 'Xin chào! Tôi là IoT Demo Bot 🚀');
});

// In ra console mọi tin nhắn nhận được
bot.on('message', (msg) => {
  console.log(`[${msg.from.username}] → ${msg.text}`);
});
