// AI Thinker ESP32-CAM. Arduino ESP32 core + official esp32-camera driver.
// Copy secrets.example.h to secrets.h (gitignored), set Wi-Fi/backend credentials.
#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <WebServer.h>
#include "esp_camera.h"
#include "secrets.h"

WebServer server(80);
uint32_t lastUpload = 0;
camera_fb_t* pending = nullptr;
bool cameraReady = false;
const uint32_t INTERVAL_MS = 30000;

bool startCamera() {
  camera_config_t c = {};
  c.ledc_channel = LEDC_CHANNEL_0; c.ledc_timer = LEDC_TIMER_0;
  c.pin_d0 = 5; c.pin_d1 = 18; c.pin_d2 = 19; c.pin_d3 = 21;
  c.pin_d4 = 36; c.pin_d5 = 39; c.pin_d6 = 34; c.pin_d7 = 35;
  c.pin_xclk = 0; c.pin_pclk = 22; c.pin_vsync = 25; c.pin_href = 23;
  c.pin_sccb_sda = 26; c.pin_sccb_scl = 27; c.pin_pwdn = 32; c.pin_reset = -1;
  c.xclk_freq_hz = 20000000; c.pixel_format = PIXFORMAT_JPEG;
  c.frame_size = FRAMESIZE_SVGA; c.jpeg_quality = 12;
  c.fb_count = 1; c.fb_location = CAMERA_FB_IN_PSRAM;
  c.grab_mode = CAMERA_GRAB_WHEN_EMPTY;
  return esp_camera_init(&c) == ESP_OK;
}

bool uploadFrame(camera_fb_t* fb) {
  if (!String(UPLOAD_URL).startsWith("https://")) {
    Serial.println("Configure HTTPS backend URL"); return false;
  }
  WiFiClientSecure tls; tls.setCACert(BACKEND_ROOT_CA);
  HTTPClient http;
  if (!http.begin(tls, UPLOAD_URL)) return false;
  http.setTimeout(20000);
  const String boundary = "RhizonFrameBoundary";
  String head = "--" + boundary + "\r\nContent-Disposition: form-data; name=\"image\"; filename=\"root.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n";
  String tail = "\r\n--" + boundary + "--\r\n";
  const size_t length = head.length() + fb->len + tail.length();
  uint8_t* body = (uint8_t*)ps_malloc(length);
  if (!body) { http.end(); return false; }
  memcpy(body, head.c_str(), head.length());
  memcpy(body + head.length(), fb->buf, fb->len);
  memcpy(body + head.length() + fb->len, tail.c_str(), tail.length());
  http.addHeader("Content-Type", "multipart/form-data; boundary=" + boundary);
  http.addHeader("X-Device-Token", DEVICE_TOKEN);
  const int status = http.POST(body, length);
  free(body); http.end();
  Serial.printf("Frame upload: HTTP %d\n", status);
  return status >= 200 && status < 300;
}

void setup() {
  Serial.begin(115200);
  cameraReady = startCamera();
  if (!cameraReady) { Serial.println("Camera init failed"); return; }
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  configTime(0, 0, "pool.ntp.org", "time.nist.gov");
  server.on("/capture", HTTP_GET, []() {
    if (pending) { server.send(503, "text/plain", "Upload pending; retry"); return; }
    camera_fb_t* fb = esp_camera_fb_get();
    if (!fb) { server.send(503, "text/plain", "No camera frame"); return; }
    server.sendHeader("Cache-Control", "no-store");
    server.setContentLength(fb->len); server.send(200, "image/jpeg", "");
    server.client().write(fb->buf, fb->len);
    esp_camera_fb_return(fb);
  });
  server.on("/health", HTTP_GET, []() { server.send(200, "application/json", "{\"camera\":true,\"sensors\":null}"); });
  server.begin();
}

void loop() {
  if (!cameraReady) { delay(1000); return; }
  server.handleClient();
  if (WiFi.status() != WL_CONNECTED) { delay(20); return; }
  if (millis() - lastUpload < INTERVAL_MS) { delay(5); return; }
  lastUpload = millis();
  if (!pending) pending = esp_camera_fb_get();
  // Keep the SAME JPEG on failure: server deduplication prevents retry duplicates.
  if (pending && uploadFrame(pending)) { esp_camera_fb_return(pending); pending = nullptr; }
}
