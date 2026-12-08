// RHIZON ESP32 DevKit / WROOM, Arduino-ESP32 4.0.0.
// Nordic UART BLE profile shared with the Flutter client.
// DS18B20: GPIO4 + 4.7k pull-up to 3.3V. Soil analog output: GPIO34, MAX 3.3V.
#include <Arduino.h>
#include <BLE.h>
#include <OneWire.h>
#include <DallasTemperature.h>

constexpr uint8_t TEMP_PIN = 4;
constexpr uint8_t SOIL_PIN = 34;
constexpr uint8_t STATUS_LED = 2;
// Set BOTH from real dry/wet calibration before enabling a moisture percentage.
constexpr int SOIL_DRY = -1;
constexpr int SOIL_WET = -1;

const BLEUUID SERVICE_UUID("6e400001-b5a3-f393-e0a9-e50e24dcca9e");
const BLEUUID RX_UUID("6e400002-b5a3-f393-e0a9-e50e24dcca9e");
const BLEUUID TX_UUID("6e400003-b5a3-f393-e0a9-e50e24dcca9e");
OneWire oneWire(TEMP_PIN);
DallasTemperature thermometer(&oneWire);
BLECharacteristic statusCharacteristic;
volatile int pendingCommand = 0;
bool active = false;
uint32_t lastSample = 0;
String statusJson = "{\"active\":false,\"camera\":\"pending\"}\n";

void publish() {
  String packet = statusJson;
  // 20-byte fragments work even with default ATT MTU 23; newline frames JSON.
  if (statusCharacteristic.getSubscribedCount() > 0) {
    for (size_t offset = 0; offset < packet.length(); offset += 20) {
      statusCharacteristic.setValue(packet.substring(offset, offset + 20));
      statusCharacteristic.notify();
      delay(12);
    }
  }
  statusCharacteristic.setValue(statusJson);  // Full value remains readable.
}

void sampleSensors() {
  thermometer.requestTemperatures();
  const float temp = thermometer.getTempCByIndex(0);
  const bool validTemp = temp != DEVICE_DISCONNECTED_C && temp >= -55 && temp <= 125;
  const int adc = analogRead(SOIL_PIN);
  const bool calibrated = SOIL_DRY >= 0 && SOIL_WET >= 0 && SOIL_DRY != SOIL_WET;
  const float moisture = calibrated ? constrain(100.0f * (SOIL_DRY - adc) / (SOIL_DRY - SOIL_WET), 0.0f, 100.0f) : 0;
  statusJson = "{\"active\":" + String(active ? "true" : "false") +
    ",\"temperature\":" + (validTemp ? String(temp, 2) : String("null")) +
    ",\"moisture\":" + (calibrated ? String(moisture, 1) : String("null")) +
    ",\"soil_adc\":" + String(adc) + ",\"calibrated\":" + (calibrated ? "true" : "false") +
    ",\"camera\":\"pending\"}\n";
  publish();
}

void setup() {
  Serial.begin(115200);
  pinMode(STATUS_LED, OUTPUT);
  pinMode(SOIL_PIN, INPUT);
  analogReadResolution(12);
  thermometer.begin();
  thermometer.setResolution(10);
  if (!BLE.begin("RHIZON-ESP32")) { Serial.println("BLE init failed"); return; }
  BLEServer server = BLE.createServer();
  server.onDisconnect([](BLEServer server, const BLEConnInfo &, uint8_t) {
    pendingCommand = 2;
    server.startAdvertising();
  });
  BLEService service = server.createService(SERVICE_UUID);
  statusCharacteristic = service.createCharacteristic(TX_UUID, BLEProperty::Read | BLEProperty::Notify, BLEPermission::ReadWriteOpen);
  statusCharacteristic.setValue(statusJson);
  BLECharacteristic control = service.createCharacteristic(RX_UUID, BLEProperty::Write, BLEPermission::ReadWriteOpen);
  control.onWrite([](BLECharacteristic characteristic, const BLEConnInfo &) {
    String command = characteristic.getStringValue(); command.trim();
    if (command == "START") { pendingCommand = 1; }
    else if (command == "STOP") { pendingCommand = 2; }
    else if (command == "STATUS") { pendingCommand = 3; }
  });
  if (!server.start()) { Serial.println("BLE server start failed"); return; }
  BLEAdvertising advertising = BLE.getAdvertising();
  advertising.addServiceUUID(SERVICE_UUID);
  advertising.start();
  Serial.println("RHIZON ready. Waiting for START over Bluetooth.");
}

void loop() {
  const int command = pendingCommand;
  pendingCommand = 0;
  if (command == 1) { active = true; digitalWrite(STATUS_LED, HIGH); sampleSensors(); lastSample = millis(); }
  else if (command == 2) { active = false; digitalWrite(STATUS_LED, LOW); statusJson = "{\"active\":false,\"camera\":\"pending\"}\n"; publish(); }
  else if (command == 3) { publish(); }
  if (active && millis() - lastSample >= 2000) { lastSample = millis(); sampleSensors(); }
  delay(10);
}
