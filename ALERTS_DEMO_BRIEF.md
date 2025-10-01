# IOT_DEMO_FULL_BRIEF.md

## 0) Mục tiêu dự án
Dự án demo cho môn IoT với **ESP32‑S3** gồm 3 phần gắn kết:
1) **Firmware (thiết bị)**: phát hiện **bất thường** (nhiệt độ cao, rò rỉ gas, offline qua LWT), publish dữ liệu & cảnh báo.
2) **Web (read‑only)**: hiển thị cảm biến/trạng thái/online theo thời gian thực qua **MQTT/WebSocket**.
3) **App di động (Flutter – control)**: gửi lệnh điều khiển **đèn/quạt** qua **MQTT/TCP**; subscribe để đồng bộ UI.

> Triết lý lớp học: tách mô‑đun để sinh viên hiểu từng lớp, nhưng dùng **cùng schema/topic** để có thể ghép thành một hệ hoàn chỉnh.

---

## 1) Kiến trúc & ràng buộc kỹ thuật

```
[ESP32‑S3] --Wi‑Fi--> [MQTT Broker]
      |                    |
      | (HTTPS)            |----> [Node‑RED/HA Dashboard] ---Telegram---> Điện thoại
      |                    |
   (Âm thanh/giọng nói tại chỗ)         (Web read‑only)         (App điều khiển)
```

- **Broker**: Mosquitto. Bật **TCP 1883** (App/Firmware) & **WebSocket 9001** (Web).
- **Bảo mật**: user/password; **LWT** để phát hiện offline.
- **Tốc độ**: sensor ~1s (demo), device heartbeat ~15s.
- **Chống nhiễu**: **EMA** + **N mẫu liên tiếp** trước khi coi là bất thường.
- **Rate‑limit alert**: tối thiểu 60s mỗi loại cảnh báo.

---

## 2) Topics & Payloads (CHUẨN HOÁ – KHÔNG đổi tên)

**Namespace lớp**: `lab/room1` (cấu hình qua `.env`).

### 2.1 Cảm biến & trạng thái
- Sensor → cloud: **`${NS}/sensor/state`**
```json
{"ts":1695890000,"temp_c":28.6,"hum_pct":62.1,"gas":1234,"lux":120}
```
- Device state → cloud (retained): **`${NS}/device/state`**
```json
{"ts":1695890000,"light":"off","fan":"on","rssi":-57,"fw":"iot-demo-1.0.0"}
```

### 2.2 Lệnh điều khiển (App → ESP32‑S3)
- **`${NS}/device/cmd`** (QoS1)
```json
{"light":"on"}           // "on" | "off" | "toggle"
{"fan":"toggle"}
{"led_rgb":[0,128,0]}    // tuỳ chọn, nếu có LED
```

### 2.3 Cảnh báo & Online
- Alert → cloud: **`${NS}/alert/event`**
```json
{"ts":1695890000,"type":"temp_high|gas_high|sensor_fault","value":420,"note":"MQ2 over threshold for 5s"}
```
- LWT (retained): **`${NS}/sys/online`**
```json
{"online":true}
```

**Quy ước quan trọng**  
- Sau khi thi hành **lệnh điều khiển**, thiết bị **phải publish** `device/state` ngay để App/Web đồng bộ.  
- Sau khi phát **alert**, thiết bị **nên publish** `device/state` (heartbeat).

---

## 3) Cấu trúc thư mục

```
repo-root/
├─ firmware_esp32s3/             # Mã thiết bị
│  └─ src/main.cpp
├─ app_flutter/                  # Ứng dụng Flutter điều khiển
│  └─ lib/main.dart
├─ web_readonly/                 # Web hiển thị (WS MQTT)
│  └─ index.html
├─ nodered/                      # Flow cảnh báo + offline (LWT) -> Telegram
│  └─ alerts_flow.json
├─ infra/
│  ├─ mosquitto.conf
│  └─ README.md
├─ .env.example                  # Biến môi trường (IP/Token/NS)
└─ IOT_DEMO_FULL_BRIEF.md        # (file này)
```

---

## 4) Biến môi trường (`.env.example`)

```
# Broker
MQTT_HOST_TCP=192.168.1.10
MQTT_PORT_TCP=1883
MQTT_HOST_WS=ws://192.168.1.10:9001
MQTT_USERNAME=user1
MQTT_PASSWORD=pass1
TOPIC_NS=lab/room1

# Telegram (server-side hoặc device-side)
TELEGRAM_BOT_TOKEN=123456:ABC...
TELEGRAM_CHAT_ID=123456789
```

> Không commit secrets thật. Dùng `.env` cục bộ / repo secrets.

---

## 5) Thông số logic mặc định (Firmware)
- `TEMP_HIGH_C = 35.0`
- `GAS_RAW_HIGH = 1800` (calibrate theo board)
- `STREAK_NEEDED = 5` (mẫu liên tiếp)
- `ALERT_COOLDOWN_MS = 60000` (60s)

---

## 6) Definition of Done (DoD)

### 6.1 Firmware (ESP32‑S3)
- [ ] Publish `sensor/state`, `device/state`, `alert/event`; thiết lập **LWT** `sys/online`.
- [ ] Lọc nhiễu (EMA) + streak + rate‑limit hoạt động.
- [ ] Gửi Telegram khi `temp_high`/`gas_high` (device‑side hoặc Node‑RED).

### 6.2 Web (read‑only)
- [ ] Connect WebSocket MQTT; subscribe 3 topic; **không publish lệnh**.
- [ ] Hiển thị temp/hum/gas/lux, light/fan/rssi/fw, online; trạng thái kết nối.

### 6.3 App Flutter (control)
- [ ] Publish lệnh đúng JSON/QoS1 lên `device/cmd`.
- [ ] Subscribe `device/state` & `sys/online` để đồng bộ UI.
- [ ] Auto‑reconnect; trạng thái Broker/Device hiển thị rõ.

---

## 7) Prompts cho GitHub Copilot (dùng Copilot Chat ở thư mục tương ứng)

> Trước tiên: `@workspace Đọc IOT_DEMO_FULL_BRIEF.md và ghi nhớ NS/JSON/DoD.`  
> Mỗi prompt yêu cầu **in ra toàn bộ nội dung file** để copy‑paste nhanh.

### (A) Firmware ESP32‑S3 – Arduino (có alert + LWT + control)
```
@workspace Tạo `firmware_esp32s3/src/main.cpp` cho ESP32‑S3 (Arduino).

Yêu cầu:
- Thư viện: WiFi.h, WiFiClientSecure.h, PubSubClient, ArduinoJson, Wire.h.
- Cấu hình đầu file: WIFI_SSID/PASS, MQTT_HOST/PORT, MQTT_USER/PASSWD, NS, TELEGRAM_BOT_TOKEN/CHAT_ID.
- Topics đúng file brief: `${NS}/sensor/state`, `${NS}/device/state`, `${NS}/device/cmd`, `${NS}/alert/event`, `${NS}/sys/online` (LWT).
- Sensor GIẢ/LẬP: temp_c, hum_pct, gas, lux (sẽ thay thật sau). Publish mỗi 1s.
- Control: xử lý {"light":"on|off|toggle"}, {"fan":"on|off|toggle"}, {"led_rgb":[r,g,b]}.
- Alert logic: EMA + streak; ngưỡng TEMP_HIGH_C/GAS_RAW_HIGH; rate‑limit 60s; khi alert -> publish `alert/event` + beep buzzer + (tuỳ chọn) gửi Telegram.
- LWT: connect kèm LWT `{"online":false}` retained; khi online publish `{"online":true}` retained; heartbeat `device/state` 15s.
- Code biên dịch được, comment ngắn gọn.

Kết quả: In nguyên văn `firmware_esp32s3/src/main.cpp`.
```

### (B) Web read‑only – MQTT over WebSocket
```
@workspace Tạo `web_readonly/index.html` (web tĩnh).

Yêu cầu:
- Dùng mqtt.js. Cho phép chỉnh MQTT_HOST_WS, MQTT_USERNAME, MQTT_PASSWORD, NS ở đầu file.
- Subscribe 3 topic: `${NS}/sensor/state`, `${NS}/device/state`, `${NS}/sys/online`.
- UI: hiển thị temp/hum/gas/lux, light/fan/rssi/fw, online; badge trạng thái kết nối (connected/reconnecting/disconnected).
- Chỉ đọc (KHÔNG publish). Có reconnect. CSS tối giản, responsive.

Kết quả: In nguyên văn `web_readonly/index.html`.
```

### (C) App Flutter điều khiển – MQTT/TCP
```
@workspace Tạo app Flutter trong `app_flutter/`:

- `pubspec.yaml`: thêm `mqtt_client` và `provider`.
- `lib/main.dart`:
  - Dùng `String.fromEnvironment` cho MQTT_HOST_TCP, MQTT_PORT_TCP, MQTT_USERNAME, MQTT_PASSWORD, TOPIC_NS.
  - Kết nối MQTT/TCP; subscribe `${NS}/device/state`, `${NS}/sys/online`.
  - Hai SwitchListTile điều khiển light/fan; nút set màu LED (tuỳ chọn).
  - Publish JSON lệnh lên `${NS}/device/cmd` (QoS1); auto‑reconnect; thanh trạng thái Broker/Device.
- Code sạch, comment ngắn.

Kết quả: In `pubspec.yaml` và `lib/main.dart`.
```

### (D) Node‑RED flow – offline (LWT) & alerts → Telegram
```
@workspace Tạo `nodered/alerts_flow.json` (import được ngay).

Yêu cầu:
- MQTT‑in `${NS}/sys/online` (JSON). Nếu online=false -> HTTP Request Telegram sendMessage "🛑 room1 offline".
- MQTT‑in `${NS}/alert/event` (JSON). Format thành "⚠️ {type} value={value} note={note}" -> Telegram.
- Thêm node debug/log. Để placeholder BOT_TOKEN/CHAT_ID dễ thay.

Kết quả: In toàn bộ JSON.
```

### (E) Hạ tầng Mosquitto + README
```
@workspace Tạo `infra/mosquitto.conf` (listener 1883, password_file; listener 9001 websockets) và `infra/README.md` (tạo user, kiểm tra mosquitto_sub/pub, giải thích retained + LWT).
```

### (F) `.env.example`
```
@workspace Tạo `.env.example` ở gốc repo đúng như IOT_DEMO_FULL_BRIEF.md và hướng dẫn copy thành `.env`.
```

---

## 8) Hướng dẫn kiểm thử nhanh (lab)

1. Nạp **firmware** (giả lập sensor). Mở Serial xem Wi‑Fi/MQTT ok.  
2. Import **Node‑RED flow**, đặt BOT_TOKEN/CHAT_ID, deploy.  
3. Mở **web_readonly** → thấy `online=true` (retained) và số liệu.  
4. Mở **app Flutter**, bật/tắt **đèn/quạt** → ESP phản hồi `device/state`, Web cập nhật tức thì.  
5. Tăng nhiệt/gas giả lập → nhận **Telegram** + beep.  
6. Rút nguồn ESP → nhận **offline** (LWT). Bật lại → `online=true`.

---

## 9) Mở rộng gợi ý
- **TinyML**: thay ngưỡng bằng quyết định học máy (TFLite Micro) để giảm false alarm.  
- **TTS/I2S**: phát câu thoại WAV “Cảnh báo rò rỉ gas tại phòng thí nghiệm”.  
- **ACL**: tài khoản read‑only cho Web, tài khoản control cho App/Firmware.

---

## 10) Quy tắc code cho Copilot
- Giữ **topic & JSON** như trên.
- Tách **cấu hình** ở đầu file; không hard‑code secrets.
- Có **reconnect** và **rate‑limit** hợp lý.
- Comment ngắn gọn, code sạch, phù hợp dạy học.
