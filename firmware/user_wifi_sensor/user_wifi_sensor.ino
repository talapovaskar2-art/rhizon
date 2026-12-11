
#include <Arduino.h>
#include <Wire.h>
#include <WiFi.h>
#include <WebServer.h>
#include <esp_system.h>
#include <hd44780.h>
#include <hd44780ioClass/hd44780_I2Cexp.h>

// ====================================
// RHIZON SENSOR MODULE
// ESP32 DevKit + LCD + Soil + Switch
// ====================================

// Wi-Fi from ESP32-CAM
const char* WIFI_SSID = "RHIZON-CAM";
const char* WIFI_PASS = "Rhizon2026";

// GPIO pins
constexpr int SOIL_PIN = 34;
constexpr int SWITCH_PIN = 27;

// LCD 1602 I2C
hd44780_I2Cexp lcd;
bool lcdOK = false;

// HTTP server
WebServer server(80);

// Sensor data
int soilRaw = 0;
int soilPercent = 0;

// Demo temperature (NOT real DS18B20)
int demoTenths = 240;
unsigned long lastDemoUpdate = 0;

// Device state
bool deviceON = false;
bool previousON = false;

// Measurement tracking
unsigned long lastMeasure = 0;
const unsigned long MEASURE_INTERVAL = 1000;

unsigned long measurementID = 0;

// Wi-Fi reconnection
unsigned long lastWiFiAttempt = 0;

// ====================================
// LCD OUTPUT
// ====================================

void printLine(int row, const String &value) {
  if (!lcdOK) return;

  lcd.setCursor(0, row);

  for (int i = 0; i < 16; i++) {
    lcd.print(
      i < value.length() ? value[i] : ' '
    );
  }
}

// ====================================
// SENSOR MEASUREMENT
// ====================================

void measureSensors() {

  uint32_t sum = 0;

  for (int i = 0; i < 32; i++) {
    sum += analogRead(SOIL_PIN);
    delay(1);
  }

  soilRaw = sum / 32;

  soilPercent = constrain(
    (int)lroundf(
      100.0f * (4095 - soilRaw) / 4095.0f
    ),
    0,
    100
  );

  unsigned long now = millis();

  if (now - lastDemoUpdate >= 3000) {
    lastDemoUpdate = now;

    demoTenths = constrain(
      demoTenths + (int)random(-2, 3),
      220,
      260
    );
  }

  printLine(
    0,
    String("Soil: ") + soilPercent + "%"
  );

  printLine(
    1,
    String("T:") +
    String(demoTenths / 10.0f, 1) +
    " C DEMO"
  );

  Serial.printf(
    "RHIZON | Soil raw=%d | "
    "Relative=%d%% | DEMO T=%.1f C\n",
    soilRaw,
    soilPercent,
    demoTenths / 10.0f
  );
}

// ====================================
// API: SENSOR DATA
// ====================================

void handleSensors() {

  String json = "{";

  json += "\"device\":\"RHIZON\",";
  json += "\"status\":\"";
  json += deviceON ? "on" : "off";
  json += "\",";

  json += "\"soil_raw\":";
  json += deviceON ? String(soilRaw) : "null";
  json += ",";

  json += "\"soil_moisture\":";
  json += deviceON ? String(soilPercent) : "null";
  json += ",";

  // No real temperature sensor in this sketch
  json += "\"temperature\":null,";
  json += "\"temperature_demo\":true,";

  json += "\"measurement_id\":";
  json += String(measurementID);

  json += "}";

  server.send(
    200,
    "application/json",
    json
  );
}

// ====================================
// API: DEVICE STATUS
// ====================================

void handleStatus() {

  String json = "{";

  json += "\"device\":\"RHIZON\",";
  json += "\"online\":true,";
  json += "\"active\":";
  json += deviceON ? "true" : "false";
  json += ",";

  json += "\"measurement_id\":";
  json += String(measurementID);

  json += "}";

  server.send(
    200,
    "application/json",
    json
  );
}

// ====================================
// WIFI CONNECTION
// ====================================

void connectWiFi() {

  Serial.println("Connecting to RHIZON-CAM...");

  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASS);

  unsigned long start = millis();

  while (
    WiFi.status() != WL_CONNECTED &&
    millis() - start < 12000
  ) {
    delay(300);
    Serial.print(".");
  }

  Serial.println();

  if (WiFi.status() == WL_CONNECTED) {
    Serial.println("WiFi CONNECTED");

    Serial.print("Sensor IP: ");
    Serial.println(WiFi.localIP());

  } else {
    Serial.println("WiFi connection failed");
  }
}

// ====================================
// SETUP
// ====================================

void setup() {

  Serial.begin(115200);
  delay(300);

  Serial.println("RHIZON STARTING");

  pinMode(SWITCH_PIN, INPUT_PULLUP);

  analogReadResolution(12);
  analogSetPinAttenuation(
    SOIL_PIN,
    ADC_11db
  );

  Wire.begin(21, 22);
  Wire.setClock(100000);
  Wire.setTimeOut(50);

  lcdOK = lcd.begin(16, 2) == 0;

  if (lcdOK) {
    lcd.backlight();
  } else {
    Serial.println("LCD initialization failed");
  }

  randomSeed(esp_random());
  demoTenths = random(230, 251);

  printLine(0, "RHIZON STARTING");
  printLine(1, "Connecting WiFi");

  // Read actual switch state at boot
  deviceON = digitalRead(SWITCH_PIN) == LOW;
  previousON = deviceON;

  connectWiFi();

  server.on(
    "/api/sensors",
    HTTP_GET,
    handleSensors
  );

  server.on(
    "/api/status",
    HTTP_GET,
    handleStatus
  );

  server.begin();

  Serial.println("RHIZON HTTP SERVER READY");

  if (deviceON) {
    measureSensors();
    measurementID++;
    lastMeasure = millis();
  } else {
    printLine(0, "RHIZON OFF");
    printLine(1, "Sensors stopped");
  }
}

// ====================================
// MAIN LOOP
// ====================================

void loop() {

  server.handleClient();

  // Read physical ON/OFF switch
  deviceON = digitalRead(SWITCH_PIN) == LOW;

  // Detect switch change
  if (deviceON != previousON) {

    previousON = deviceON;

    if (deviceON) {

      Serial.println("RHIZON ON");

      printLine(0, "RHIZON ON");
      printLine(1, "Measuring...");

      measureSensors();

      // New measurement event
      measurementID++;

      lastMeasure = millis();

      Serial.printf(
        "NEW MEASUREMENT ID: %lu\n",
        measurementID
      );

    } else {

      Serial.println("RHIZON OFF");

      printLine(0, "RHIZON OFF");
      printLine(1, "Sensors stopped");
    }
  }

  // Regular sensor updates
  if (
    deviceON &&
    millis() - lastMeasure >= MEASURE_INTERVAL
  ) {
    lastMeasure = millis();
    measureSensors();
  }

  // Reconnect Wi-Fi if disconnected
  if (
    WiFi.status() != WL_CONNECTED &&
    millis() - lastWiFiAttempt >= 10000
  ) {
    lastWiFiAttempt = millis();

    Serial.println("Reconnecting WiFi...");
    WiFi.reconnect();
  }

  delay(20);
}
