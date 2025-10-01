# IoT Demo System - Chapter 4.3.2

🏠 **Hệ thống IoT Demo hoàn chỉnh** với giám sát môi trường, điều khiển thiết bị từ xa và hệ thống cảnh báo thông minh.

## 📋 Mục lục

- [Tổng quan hệ thống](#-tổng-quan-hệ-thống)
- [Kiến trúc hệ thống](#-kiến-trúc-hệ-thống)
- [Tính năng chính](#-tính-năng-chính)
- [Yêu cầu hệ thống](#-yêu-cầu-hệ-thống)
- [Hướng dẫn cài đặt](#-hướng-dẫn-cài-đặt)
- [Cách sử dụng](#-cách-sử-dụng)
- [API Documentation](#-api-documentation)
- [Troubleshooting](#-troubleshooting)
- [Đóng góp](#-đóng-góp)

## 🎯 Tổng quan hệ thống

Đây là một hệ thống IoT demo hoàn chỉnh bao gồm:

- **ESP32-S3 Firmware**: Firmware cho vi điều khiển ESP32-S3
- **Web Dashboard**: Giao diện web giám sát real-time
- **Flutter Mobile App**: Ứng dụng di động điều khiển thiết bị
- **MQTT Broker Simulation**: Mô phỏng MQTT broker với WebSocket
- **Alert System**: Hệ thống cảnh báo thông minh
- **Telegram Bot Integration**: Gửi thông báo qua Telegram

## 🏗️ Kiến trúc hệ thống

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   ESP32-S3      │    │  Flutter App    │    │  Web Dashboard  │
│   Firmware      │    │  (Mobile)       │    │  (Browser)      │
└─────────┬───────┘    └─────────┬───────┘    └─────────┬───────┘
          │                      │                      │
          │              WebSocket Connection           │
          │                      │                      │
          └──────────────────────┼──────────────────────┘
                                 │
                  ┌──────────────┴──────────────┐
                  │     MQTT WebSocket          │
                  │     Broker Simulator        │
                  │     (Port: 9001)            │
                  └──────────────┬──────────────┘
                                 │
          ┌──────────────────────┼──────────────────────┐
          │                      │                      │
    ┌─────┴───────┐    ┌─────────┴───────┐    ┌─────────┴───────┐
    │   Alert     │    │   Telegram      │    │   HTTP Server   │
    │   System    │    │   Bot API       │    │   (Port: 8080)  │
    │             │    │   (Port: 4000)  │    │                 │
    └─────────────┘    └─────────────────┘    └─────────────────┘
```

### 🔄 Luồng dữ liệu

```
[ESP32-S3] ──MQTT──> [WebSocket Broker] ──> [Web Dashboard]
     │                        │                      │
     │                        └──> [Flutter App] ────┘
     │                        │
     └──> [Alert System] ──> [Telegram Bot] ──> [📱 Notification]
```

## ✨ Tính năng chính

### 📊 Giám sát môi trường
- **Nhiệt độ**: Giám sát nhiệt độ môi trường (°C)
- **Độ ẩm**: Theo dõi độ ẩm không khí (%)
- **Khí gas**: Phát hiện rò rỉ khí gas
- **Ánh sáng**: Đo cường độ ánh sáng (lux)

### 🎛️ Điều khiển thiết bị
- **Đèn LED**: Bật/tắt và điều chỉnh màu RGB
- **Quạt**: Điều khiển on/off
- **Thiết bị khác**: Mở rộng dễ dàng

### 🚨 Hệ thống cảnh báo
- **Ngưỡng nhiệt độ**: Cảnh báo khi > 35°C
- **Phát hiện gas**: Alert khi > 1800 ppm
- **Streak detection**: Xác nhận 3 lần liên tiếp
- **Cooldown**: Tránh spam notification (10s)

### 📱 Thông báo Telegram
- Cảnh báo nhiệt độ cao
- Báo động rò rỉ gas
- Thông báo thiết bị offline/online
- Lịch sử sự kiện

## 💻 Yêu cầu hệ thống

### Phần mềm cần thiết
- **Node.js** >= 16.0.0
- **Python** >= 3.8
- **Flutter** >= 3.0.0
- **Git**

### Phần cứng (tùy chọn)
- ESP32-S3 DevKit
- DHT22 sensor (nhiệt độ, độ ẩm)
- MQ-2 gas sensor
- LDR light sensor
- RGB LED
- Relay module

## 🚀 Hướng dẫn cài đặt

### 1. Clone Repository

```bash
git clone https://github.com/nguyentrungkiet/demo_chuong4_3_2.git
cd demo_chuong4_3_2
```

### 2. Cài đặt Node.js Dependencies

```bash
# Cài đặt các package cần thiết
npm install

# Kiểm tra package.json đã được tạo
npm list
```

### 3. Setup Flutter Environment

```bash
# Di chuyển đến thư mục Flutter app
cd app_flutter

# Cài đặt dependencies
flutter pub get

# Kiểm tra Flutter setup
flutter doctor

# Quay về thư mục gốc
cd ..
```

### 4. Cấu hình ESP32-S3 (Tùy chọn)

```bash
# Firmware được lưu trong firmware_esp32s3/src/main.cpp
# Sử dụng PlatformIO hoặc Arduino IDE để compile và flash
```

### 5. Cấu hình môi trường

Tạo file `.env` (optional):
```bash
# MQTT Configuration
MQTT_BROKER=ws://localhost:9001
DEVICE_NAMESPACE=lab/room1

# Alert Thresholds
TEMP_THRESHOLD=35
GAS_THRESHOLD=1800
ALERT_STREAK=3
COOLDOWN_SECONDS=10

# Telegram Bot (optional)
TELEGRAM_BOT_TOKEN=your_bot_token
TELEGRAM_CHAT_ID=your_chat_id
```

## 📖 Cách sử dụng

### 🔧 Khởi động hệ thống

#### Cách 1: Khởi động từng service

```bash
# Terminal 1: MQTT WebSocket Broker
npm start

# Terminal 2: Web Server cho Dashboard  
python -m http.server 8080 --directory .

# Terminal 3: Telegram Bot API
npm run telegram

# Terminal 4: Alert System
npm run alerts

# Terminal 5: Flutter App (optional)
cd app_flutter
flutter run -d web-server --web-port=3000
```

#### Cách 2: Khởi động nhanh (Recommended)

```bash
# Khởi động tất cả services song song
npm start & python -m http.server 8080 --directory . & npm run telegram & npm run alerts
```

### 🌐 Truy cập các giao diện

| Service | URL | Mô tả |
|---------|-----|-------|
| **Web Dashboard** | http://localhost:8080/demo_dashboard.html | Giao diện giám sát chính |
| **Flutter App** | http://localhost:3000 | Ứng dụng di động (web) |
| **Telegram Bot** | http://localhost:4000 | API endpoint cho bot |
| **MQTT WebSocket** | ws://localhost:9001 | WebSocket broker |

### 📊 Giám sát dữ liệu

1. **Truy cập Web Dashboard**: http://localhost:8080/demo_dashboard.html
2. Kiểm tra trạng thái kết nối (WebSocket: Connected)
3. Theo dõi dữ liệu sensor real-time:
   - 🌡️ Temperature
   - 💧 Humidity  
   - 💨 Gas Level
   - ☀️ Light Level

### 🎛️ Điều khiển thiết bị

#### Từ Flutter App:
1. Truy cập: http://localhost:3000
2. Sử dụng các nút điều khiển:
   - Toggle đèn LED
   - Bật/tắt quạt
   - Điều chỉnh màu RGB

#### Từ MQTT Commands:
```javascript
// Điều khiển đèn
ws.send(JSON.stringify({
  type: 'command',
  topic: 'iot/light', 
  payload: { state: true }
}));

// Điều khiển quạt
ws.send(JSON.stringify({
  type: 'command',
  topic: 'iot/fan',
  payload: { state: false }
}));
```

### 🚨 Hệ thống cảnh báo

Alert system sẽ tự động:
1. **Monitor sensors**: Theo dõi ngưỡng nhiệt độ và gas
2. **Streak detection**: Xác nhận 3 lần liên tiếp
3. **Send alerts**: Gửi thông báo qua Telegram
4. **Cooldown**: Chờ 10s trước alert tiếp theo

Các loại cảnh báo:
- 🔥 **HIGH TEMPERATURE ALERT**: Nhiệt độ > 35°C
- ☠️ **GAS LEAK ALERT**: Gas level > 1800
- 🛑 **DEVICE OFFLINE**: Thiết bị mất kết nối
- ✅ **DEVICE ONLINE**: Thiết bị đã kết nối lại

## 📡 API Documentation

### MQTT WebSocket API

#### Subscribe to topics
```javascript
ws.send(JSON.stringify({
  type: 'subscribe',
  topic: 'lab/room1/+/+'
}));
```

#### Device Control Commands
```javascript
// Light control
{
  type: 'command',
  topic: 'iot/light',
  payload: { state: true/false }
}

// Fan control  
{
  type: 'command',
  topic: 'iot/fan',
  payload: { state: true/false }
}

// RGB LED control
{
  type: 'command', 
  topic: 'iot/led',
  payload: { r: 255, g: 0, b: 0 }
}
```

#### Sensor Data Format
```javascript
{
  topic: 'lab/room1/sensor/state',
  payload: {
    timestamp: 1627834567890,
    temp_c: 28.5,
    hum_pct: 65.2, 
    gas: 1200,
    lux: 350
  }
}
```

### Telegram Bot API

#### Send Alert
```bash
curl -X POST http://localhost:4000/send-alert \
  -H "Content-Type: application/json" \
  -d '{"message": "🔥 HIGH TEMPERATURE ALERT", "priority": "high"}'
```

#### Get Bot Status
```bash
curl http://localhost:4000/status
```

## 🔧 Troubleshooting

### Các lỗi thường gặp

#### 1. WebSocket Connection Failed
```bash
# Kiểm tra MQTT broker
netstat -an | findstr :9001

# Restart MQTT service
npm start
```

#### 2. Dashboard không hiển thị dữ liệu
```bash
# Kiểm tra web server
netstat -an | findstr :8080

# Restart web server
python -m http.server 8080 --directory .
```

#### 3. Flutter app không chạy
```bash
# Kiểm tra Flutter
flutter doctor

# Clean và rebuild
cd app_flutter
flutter clean
flutter pub get
flutter run -d web-server --web-port=3000
```

#### 4. Alert system không gửi thông báo
```bash
# Kiểm tra Telegram bot
curl http://localhost:4000/status

# Restart alert services
npm run telegram
npm run alerts
```

### Debug Mode

Bật debug mode trong các file:
```javascript
// mqtt_simulator.js
const DEBUG = true;

// alert_system.js  
const VERBOSE_LOGGING = true;
```

### Logs và Monitoring

```bash
# Xem log MQTT broker
npm start

# Monitor HTTP requests
python -m http.server 8080 --directory . --bind 127.0.0.1

# Check Node processes
tasklist | findstr node

# Kill all Node processes (if needed)
taskkill /F /IM node.exe
```

## 🛠️ Development

### Project Structure

```
demo_chuong4_3_2/
├── 📁 firmware_esp32s3/          # ESP32 firmware code
│   └── src/main.cpp
├── 📁 app_flutter/               # Flutter mobile app
│   ├── lib/main.dart
│   ├── lib/main_mqtt.dart
│   └── pubspec.yaml
├── 📁 web_readonly/              # Static web files
├── 📁 infra/                     # Infrastructure configs
│   └── mosquitto.conf
├── 📄 mqtt_simulator.js          # MQTT WebSocket broker
├── 📄 telegram_bot_simulator.js  # Telegram bot API
├── 📄 alert_system.js           # Alert monitoring system
├── 📄 demo_dashboard.html       # Web dashboard
├── 📄 package.json              # Node.js dependencies  
└── 📄 README.md                 # This file
```

### Adding New Sensors

1. **Update ESP32 firmware**:
```cpp
// firmware_esp32s3/src/main.cpp
float readNewSensor() {
  // Your sensor reading code
  return sensorValue;
}
```

2. **Update MQTT simulator**:
```javascript  
// mqtt_simulator.js
const sensorData = {
  // ... existing sensors
  newSensor: readNewSensorValue()
};
```

3. **Update web dashboard**:
```html
<!-- demo_dashboard.html -->
<div class="metric">
  <span class="metric-label">🆕 New Sensor</span>
  <span id="newSensor" class="metric-value">--</span>
</div>
```

### Adding New Device Controls

1. **Update Flutter app**:
```dart
// app_flutter/lib/main.dart
void controlNewDevice(bool state) {
  sendMQTTCommand('iot/newdevice', {'state': state});
}
```

2. **Update MQTT broker**:
```javascript
// mqtt_simulator.js
case 'iot/newdevice':
  deviceState.newDevice = payload.state;
  broadcastDeviceState();
  break;
```

## 🤝 Đóng góp

Chúng tôi hoan nghênh mọi đóng góp! 

### Cách đóng góp:

1. **Fork** repository này
2. Tạo **feature branch**: `git checkout -b feature/amazing-feature`  
3. **Commit** thay đổi: `git commit -m 'Add amazing feature'`
4. **Push** lên branch: `git push origin feature/amazing-feature`
5. Tạo **Pull Request**

### Guidelines:

- Tuân thủ coding style hiện tại
- Thêm tests cho tính năng mới
- Cập nhật documentation
- Đảm bảo CI/CD pass

## 📞 Liên hệ & Hỗ trợ

- **Author**: Nguyen Trung Kiet
- **GitHub**: https://github.com/nguyentrungkiet
- **Repository**: https://github.com/nguyentrungkiet/demo_chuong4_3_2
- **Issues**: [GitHub Issues](https://github.com/nguyentrungkiet/demo_chuong4_3_2/issues)

## 📄 License

Dự án này được cấp phép dưới [MIT License](LICENSE).

## 🏷️ Version History

- **v1.0.0** (2025-09-29): Initial release
  - Complete IoT ecosystem
  - Web dashboard with real-time monitoring
  - Flutter app with device controls  
  - MQTT WebSocket simulation
  - Alert system with Telegram integration
  - Comprehensive documentation

---

⭐ **Nếu project này hữu ích, hãy cho chúng tôi một star!** ⭐

📚 **Để biết thêm chi tiết, vui lòng xem [ALERTS_DEMO_BRIEF.md](ALERTS_DEMO_BRIEF.md)**
