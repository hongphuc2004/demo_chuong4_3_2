#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <PubSubClient.h>
#include <ArduinoJson.h>
#include <Wire.h>
#include <time.h>

// ===================== CONFIGURATION =====================
// WiFi settings
const char* WIFI_SSID = "Phúc pu";
const char* WIFI_PASS = "phuc732004";
  
// MQTT settings  
const char* MQTT_HOST = "192.168.106.153";   
const int MQTT_PORT = 1883;
const char* MQTT_USER = "mobile_app_user";
const char* MQTT_PASSWD = "123456";

// Topic namespace
const char* NS = "lab/room1";

// Telegram settings
const char* TELEGRAM_BOT_TOKEN = "xxx"; // token
const char* TELEGRAM_CHAT_ID = "5117043343";

// Alert thresholds
const float TEMP_HIGH_C = 35.0;
const int GAS_RAW_HIGH = 1800;
const int STREAK_NEEDED = 5;
const unsigned long ALERT_COOLDOWN_MS = 60000; // 60 seconds

// Pins
const int BUZZER_PIN = 23;
const int LED_PIN = 2;

// ===================== GLOBAL VARIABLES =====================
WiFiClient wifiClient;
PubSubClient mqttClient(wifiClient);

// Device state
bool lightState = false;
bool fanState = false;
int ledR = 0, ledG = 0, ledB = 0;

// Sensor data with EMA filtering
float tempC = 25.0;
float humPct = 60.0;
int gasRaw = 1200;
int lux = 100;

// Alert tracking
int tempHighStreak = 0;
int gasHighStreak = 0;
unsigned long lastTempAlert = 0;
unsigned long lastGasAlert = 0;

// Timing
unsigned long lastSensorPublish = 0;
unsigned long lastHeartbeat = 0;
const unsigned long SENSOR_INTERVAL = 1000; // 1s
const unsigned long HEARTBEAT_INTERVAL = 15000; // 15s

// Topics
String topicSensorState;
String topicDeviceState;
String topicDeviceCmd;
String topicAlertEvent;
String topicSysOnline;

// ===================== TIME =====================
const char* ntpServer = "pool.ntp.org";
const long gmtOffset_sec = 7 * 3600; // GMT+7 for Vietnam
const int daylightOffset_sec = 0;

String getTimestamp() {
  struct tm timeinfo;
  if (!getLocalTime(&timeinfo)) {
    return "no_time";
  }
  char buffer[30];
  strftime(buffer, sizeof(buffer), "%Y-%m-%d %H:%M:%S", &timeinfo);
  return String(buffer);
}

// ===================== PROTOTYPES =====================
void connectWiFi();
void connectMqtt();
void onMqttMessage(char* topic, byte* payload, unsigned int length);
void handleDeviceCommand(String message);
void updateSensorReadings();
void publishSensorState();
void publishDeviceState();
void checkAlerts(unsigned long now);
void publishAlert(String type, float value, String note);
void beepAlert();
void sendTelegramAlert(String message);

// ===================== SETUP & LOOP =====================
void setup() {
  Serial.begin(115200);
  
  pinMode(BUZZER_PIN, OUTPUT);
  pinMode(LED_PIN, OUTPUT);
  
  // Build topic strings
  topicSensorState = String(NS) + "/sensor/state";
  topicDeviceState = String(NS) + "/device/state";
  topicDeviceCmd   = String(NS) + "/device/cmd";
  topicAlertEvent  = String(NS) + "/alert/event";
  topicSysOnline   = String(NS) + "/sys/online";
  
  connectWiFi();
  configTime(gmtOffset_sec, daylightOffset_sec, ntpServer);
  
  mqttClient.setServer(MQTT_HOST, MQTT_PORT);
  mqttClient.setCallback(onMqttMessage);
  
  connectMqtt();
  
  Serial.println("🚀 ESP32-S3 IoT Demo Ready!");
}

void loop() {
  if (!mqttClient.connected()) {
    connectMqtt();
  }
  mqttClient.loop();
  
  unsigned long now = millis();
  updateSensorReadings();
  
  if (now - lastSensorPublish >= SENSOR_INTERVAL) {
    publishSensorState();
    lastSensorPublish = now;
  }
  
  if (now - lastHeartbeat >= HEARTBEAT_INTERVAL) {
    publishDeviceState();
    lastHeartbeat = now;
  }
  
  checkAlerts(now);
  delay(100);
}

// ===================== WIFI =====================
void connectWiFi() {
  Serial.print("Connecting to WiFi");
  WiFi.begin(WIFI_SSID, WIFI_PASS);
  
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  
  Serial.println();
  Serial.print("✅ WiFi connected! IP: ");
  Serial.println(WiFi.localIP());
}

// ===================== MQTT =====================
void connectMqtt() {
  while (!mqttClient.connected()) {
    Serial.print("Connecting to MQTT...");
    
    String lwtMsg = "{\"online\":false}";
    
    if (mqttClient.connect("ESP32-S3-IoT", MQTT_USER, MQTT_PASSWD,
                          topicSysOnline.c_str(), 1, true, lwtMsg.c_str())) {
      Serial.println(" connected!");
      
      String onlineMsg = "{\"online\":true}";
      mqttClient.publish(topicSysOnline.c_str(), onlineMsg.c_str(), true);
      mqttClient.subscribe(topicDeviceCmd.c_str(), 1);
      publishDeviceState();
      
    } else {
      Serial.print(" failed, rc=");
      Serial.print(mqttClient.state());
      Serial.println(" retrying in 5 seconds");
      delay(5000);
    }
  }
}

void onMqttMessage(char* topic, byte* payload, unsigned int length) {
  String message = "";
  for (int i = 0; i < length; i++) {
    message += (char)payload[i];
  }
  Serial.println("📩 Received: " + String(topic) + " = " + message);
  
  if (String(topic) == topicDeviceCmd) {
    handleDeviceCommand(message);
  }
}

// ===================== DEVICE COMMANDS =====================
void handleDeviceCommand(String message) {
  StaticJsonDocument<200> doc;
  DeserializationError error = deserializeJson(doc, message);
  
  if (error) {
    Serial.println("❌ Failed to parse command JSON");
    return;
  }
  
  bool stateChanged = false;
  
  if (doc.containsKey("light")) {
    String lightCmd = doc["light"].as<String>();
    if (lightCmd == "on") lightState = true;
    else if (lightCmd == "off") lightState = false;
    else if (lightCmd == "toggle") lightState = !lightState;
    stateChanged = true;
    digitalWrite(LED_PIN, lightState ? HIGH : LOW);
  }
  
  if (doc.containsKey("fan")) {
    String fanCmd = doc["fan"].as<String>();
    if (fanCmd == "on") fanState = true;
    else if (fanCmd == "off") fanState = false;
    else if (fanCmd == "toggle") fanState = !fanState;
    stateChanged = true;
  }
  
  if (doc.containsKey("led_rgb")) {
    JsonArray rgb = doc["led_rgb"];
    if (rgb.size() >= 3) {
      ledR = rgb[0]; ledG = rgb[1]; ledB = rgb[2];
      stateChanged = true;
    }
  }
  
  if (stateChanged) {
    publishDeviceState();
  }
}

// ===================== SENSORS =====================
void updateSensorReadings() {
  float alpha = 0.1;
  float newTemp = 25.0 + random(0, 1500) / 100.0;
  tempC = alpha * newTemp + (1 - alpha) * tempC;
  
  float newHum = 40.0 + random(0, 4000) / 100.0;
  humPct = alpha * newHum + (1 - alpha) * humPct;
  
  int newGas = 1000 + random(0, 1000);
  gasRaw = alpha * newGas + (1 - alpha) * gasRaw;
  
  int newLux = random(0, 1000);
  lux = alpha * newLux + (1 - alpha) * lux;
}

// ===================== PUBLISH =====================
void publishSensorState() {
  StaticJsonDocument<200> doc;
  doc["ts"] = getTimestamp();
  doc["temp_c"] = round(tempC * 10) / 10.0;
  doc["hum_pct"] = round(humPct * 10) / 10.0;
  doc["gas"] = gasRaw;
  doc["lux"] = lux;
  
  String payload;
  serializeJson(doc, payload);
  mqttClient.publish(topicSensorState.c_str(), payload.c_str());
}

void publishDeviceState() {
  StaticJsonDocument<300> doc;
  doc["ts"] = getTimestamp();
  doc["light"] = lightState ? "on" : "off";
  doc["fan"] = fanState ? "on" : "off";
  doc["rssi"] = WiFi.RSSI();
  doc["fw"] = "iot-demo-1.0.0";
  
  String payload;
  serializeJson(doc, payload);
  mqttClient.publish(topicDeviceState.c_str(), payload.c_str(), true);
}

// ===================== ALERTS =====================
void checkAlerts(unsigned long now) {
  if (tempC >= TEMP_HIGH_C) {
    tempHighStreak++;
    if (tempHighStreak >= STREAK_NEEDED && (now - lastTempAlert) >= ALERT_COOLDOWN_MS) {
      publishAlert("temp_high", tempC, "Temperature over threshold");
      beepAlert();
      sendTelegramAlert("🌡️ High temperature: " + String(tempC) + "°C");
      lastTempAlert = now;
      tempHighStreak = 0;
    }
  } else tempHighStreak = 0;
  
  if (gasRaw >= GAS_RAW_HIGH) {
    gasHighStreak++;
    if (gasHighStreak >= STREAK_NEEDED && (now - lastGasAlert) >= ALERT_COOLDOWN_MS) {
      publishAlert("gas_high", gasRaw, "Gas over threshold");
      beepAlert();
      sendTelegramAlert("💨 Gas leak detected: " + String(gasRaw));
      lastGasAlert = now;
      gasHighStreak = 0;
    }
  } else gasHighStreak = 0;
}

void publishAlert(String type, float value, String note) {
  StaticJsonDocument<300> doc;
  doc["ts"] = getTimestamp();
  doc["type"] = type;
  doc["value"] = value;
  doc["note"] = note;
  
  String payload;
  serializeJson(doc, payload);
  mqttClient.publish(topicAlertEvent.c_str(), payload.c_str());
  publishDeviceState();
}

void beepAlert() {
  for (int i = 0; i < 3; i++) {
    digitalWrite(BUZZER_PIN, HIGH);
    delay(200);
    digitalWrite(BUZZER_PIN, LOW);
    delay(200);
  }
}

// ===================== TELEGRAM =====================
void checkAlerts(unsigned long now) {
  if (tempC >= TEMP_HIGH_C) {
    tempHighStreak++;
    if (tempHighStreak >= STREAK_NEEDED && (now - lastTempAlert) >= ALERT_COOLDOWN_MS) {
      publishAlert("temp_high", tempC, "Temperature over threshold");
      beepAlert();
      lastTempAlert = now;
      tempHighStreak = 0;
    }
  } else tempHighStreak = 0;
  
  if (gasRaw >= GAS_RAW_HIGH) {
    gasHighStreak++;
    if (gasHighStreak >= STREAK_NEEDED && (now - lastGasAlert) >= ALERT_COOLDOWN_MS) {
      publishAlert("gas_high", gasRaw, "Gas over threshold");
      beepAlert();
      lastGasAlert = now;
      gasHighStreak = 0;
    }
  } else gasHighStreak = 0;
}

void publishAlert(String type, float value, String note) {
  StaticJsonDocument<300> doc;
  doc["ts"] = getTimestamp();
  doc["type"] = type;
  doc["value"] = value;
  doc["note"] = note;
  
  String payload;
  serializeJson(doc, payload);
  mqttClient.publish(topicAlertEvent.c_str(), payload.c_str());
  publishDeviceState();
}
