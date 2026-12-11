
#include "esp_camera.h"
#include <WiFi.h>
#include <WebServer.h>

// =====================================
// RHIZON CAMERA - WIFI SETTINGS
// =====================================

const char* ssid = "RHIZON-CAM";
const char* password = "Rhizon2026";

// =====================================
// AI THINKER ESP32-CAM PINS
// =====================================

#define PWDN_GPIO_NUM     32
#define RESET_GPIO_NUM    -1
#define XCLK_GPIO_NUM      0
#define SIOD_GPIO_NUM     26
#define SIOC_GPIO_NUM     27

#define Y9_GPIO_NUM      35
#define Y8_GPIO_NUM      34
#define Y7_GPIO_NUM      39
#define Y6_GPIO_NUM      36
#define Y5_GPIO_NUM      21
#define Y4_GPIO_NUM      19
#define Y3_GPIO_NUM      18
#define Y2_GPIO_NUM       5

#define VSYNC_GPIO_NUM   25
#define HREF_GPIO_NUM    23
#define PCLK_GPIO_NUM    22

WebServer server(80);

bool cameraReady = false;

// =====================================
// MAIN WEB PAGE
// =====================================

void handleRoot() {
  String html = R"rawliteral(
<!DOCTYPE html>
<html>
<head>
<meta name="viewport"
content="width=device-width, initial-scale=1">
<title>RHIZON Camera</title>
<style>
body {
  background: #101820;
  color: white;
  font-family: Arial;
  text-align: center;
  padding: 20px;
}
h1 { color: #4ade80; }
img {
  width: 100%;
  max-width: 640px;
  border-radius: 12px;
}
a {
  display: inline-block;
  background: #22c55e;
  color: black;
  padding: 12px 20px;
  margin: 10px;
  border-radius: 8px;
  text-decoration: none;
}
</style>
</head>
<body>
<h1>RHIZON</h1>
<h3>Root Monitoring Camera</h3>
<img src="/stream">
<br>
<a href="/capture">Take Photo</a>
<a href="/api/status">Device Status</a>
</body>
</html>
)rawliteral";

  server.send(200, "text/html", html);
}

// =====================================
// CAPTURE PHOTO
// =====================================

void handleCapture() {
  if (!cameraReady) {
    server.send(503, "text/plain",
                "Camera unavailable");
    return;
  }

  camera_fb_t* fb = esp_camera_fb_get();

  if (!fb) {
    server.send(500, "text/plain",
                "Camera capture failed");
    return;
  }

  size_t frameLen = fb->len;

  server.sendHeader(
    "Access-Control-Allow-Origin", "*"
  );

  server.sendHeader(
    "Cache-Control", "no-store"
  );

  server.setContentLength(frameLen);
  server.send(200, "image/jpeg", "");

  WiFiClient client = server.client();
  client.write(fb->buf, frameLen);

  esp_camera_fb_return(fb);
}

// =====================================
// LIVE STREAM
// =====================================

void handleStream() {
  if (!cameraReady) {
    server.send(503, "text/plain",
                "Camera unavailable");
    return;
  }

  WiFiClient client = server.client();

  client.print(
    "HTTP/1.1 200 OK\r\n"
    "Content-Type: multipart/x-mixed-replace;"
    "boundary=frame\r\n"
    "Access-Control-Allow-Origin: *\r\n"
    "Cache-Control: no-cache\r\n\r\n"
  );

  while (client.connected()) {
    camera_fb_t* fb = esp_camera_fb_get();

    if (!fb) {
      Serial.println("Frame capture failed");
      break;
    }

    size_t frameLen = fb->len;

    client.printf(
      "--frame\r\n"
      "Content-Type: image/jpeg\r\n"
      "Content-Length: %u\r\n\r\n",
      (unsigned int)frameLen
    );

    size_t written = client.write(
      fb->buf, frameLen
    );

    client.print("\r\n");

    esp_camera_fb_return(fb);

    if (written != frameLen) {
      break;
    }

    delay(150);
  }

  client.stop();
}

// =====================================
// API STATUS
// =====================================

void handleStatus() {
  String json = "{";
  json += "\"device\":\"RHIZON-CAM\",";
  json += "\"status\":\"online\",";
  json += "\"camera_ready\":";
  json += cameraReady ? "true" : "false";
  json += ",";
  json += "\"ip\":\"";
  json += WiFi.softAPIP().toString();
  json += "\",";
  json += "\"clients\":";
  json += String(WiFi.softAPgetStationNum());
  json += "}";

  server.sendHeader(
    "Access-Control-Allow-Origin", "*"
  );

  server.send(200, "application/json", json);
}

// =====================================
// CAMERA INITIALIZATION
// =====================================

void setupCamera() {
  Serial.println("Initializing camera...");

  camera_config_t config = {};

  config.ledc_channel = LEDC_CHANNEL_0;
  config.ledc_timer = LEDC_TIMER_0;

  config.pin_d0 = Y2_GPIO_NUM;
  config.pin_d1 = Y3_GPIO_NUM;
  config.pin_d2 = Y4_GPIO_NUM;
  config.pin_d3 = Y5_GPIO_NUM;
  config.pin_d4 = Y6_GPIO_NUM;
  config.pin_d5 = Y7_GPIO_NUM;
  config.pin_d6 = Y8_GPIO_NUM;
  config.pin_d7 = Y9_GPIO_NUM;

  config.pin_xclk = XCLK_GPIO_NUM;
  config.pin_pclk = PCLK_GPIO_NUM;
  config.pin_vsync = VSYNC_GPIO_NUM;
  config.pin_href = HREF_GPIO_NUM;

  config.pin_sccb_sda = SIOD_GPIO_NUM;
  config.pin_sccb_scl = SIOC_GPIO_NUM;

  config.pin_pwdn = PWDN_GPIO_NUM;
  config.pin_reset = RESET_GPIO_NUM;

  config.xclk_freq_hz = 20000000;
  config.pixel_format = PIXFORMAT_JPEG;

  // Lower resolution for stability
  config.frame_size = FRAMESIZE_QVGA;
  config.jpeg_quality = 15;
  config.fb_count = 1;

  if (psramFound()) {
    config.fb_location = CAMERA_FB_IN_PSRAM;
  } else {
    config.fb_location = CAMERA_FB_IN_DRAM;
  }

  config.grab_mode = CAMERA_GRAB_WHEN_EMPTY;

  esp_err_t err = esp_camera_init(&config);

  if (err != ESP_OK) {
    Serial.printf(
      "Camera init failed: 0x%x\n", err
    );
    cameraReady = false;
    return;
  }

  cameraReady = true;
  Serial.println("Camera initialized!");
}

// =====================================
// WIFI ACCESS POINT
// =====================================

void setupWiFi() {
  Serial.println("Starting RHIZON WiFi...");

  WiFi.mode(WIFI_AP);

  WiFi.setSleep(false);

  bool started = WiFi.softAP(
    ssid,
    password,
    1,
    0,
    2
  );

  if (!started) {
    Serial.println("WiFi AP FAILED!");
    return;
  }

  Serial.println("========================");
  Serial.println("RHIZON WIFI STARTED");
  Serial.print("SSID: ");
  Serial.println(ssid);

  Serial.print("PASSWORD: ");
  Serial.println(password);

  Serial.print("IP ADDRESS: ");
  Serial.println(WiFi.softAPIP());

  Serial.println("========================");
}

// =====================================
// SETUP
// =====================================

void setup() {
  Serial.begin(115200);
  delay(1000);

  Serial.println();
  Serial.println("========================");
  Serial.println("RHIZON CAMERA STARTING");
  Serial.println("========================");

  setupCamera();

  setupWiFi();

  server.on("/", HTTP_GET, handleRoot);
  server.on("/capture", HTTP_GET, handleCapture);
  server.on("/stream", HTTP_GET, handleStream);
  server.on("/api/status", HTTP_GET, handleStatus);

  server.begin();

  Serial.println("HTTP server started!");
  Serial.println("RHIZON READY!");
}

// =====================================
// LOOP
// =====================================

void loop() {
  server.handleClient();
  delay(2);
}
