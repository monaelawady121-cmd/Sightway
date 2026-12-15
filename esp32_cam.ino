


/*
  Smart Blind Stick - CAMERA board (ESP32-CAM, AI Thinker)
  Optimized for lower streaming latency
*/

#include "esp_camera.h"
#include <WiFi.h>
#include "esp_http_server.h"

// ---------- Hotspot Credentials ----------
const char *WIFI_SSID = "A14 الخاص بـ Rahma";
const char *WIFI_PASSWORD = "111222333";

const bool FLIP_VERTICAL = false;
const bool MIRROR_HORIZONTAL = false;

// ---------- AI Thinker ESP32-CAM Pins ----------
#define PWDN_GPIO_NUM     32
#define RESET_GPIO_NUM    -1
#define XCLK_GPIO_NUM      0
#define SIOD_GPIO_NUM     26
#define SIOC_GPIO_NUM     27
#define Y9_GPIO_NUM       35
#define Y8_GPIO_NUM       34
#define Y7_GPIO_NUM       39
#define Y6_GPIO_NUM       36
#define Y5_GPIO_NUM       21
#define Y4_GPIO_NUM       19
#define Y3_GPIO_NUM       18
#define Y2_GPIO_NUM        5
#define VSYNC_GPIO_NUM    25
#define HREF_GPIO_NUM     23
#define PCLK_GPIO_NUM     22

httpd_handle_t web_httpd = NULL;
httpd_handle_t stream_httpd = NULL;

static const char *STREAM_TYPE =
    "multipart/x-mixed-replace;boundary=frame";

static const char *STREAM_BOUNDARY =
    "\r\n--frame\r\n";

static const char *STREAM_PART =
    "Content-Type: image/jpeg\r\nContent-Length: %u\r\n\r\n";

// ---------- Main Page ----------
static esp_err_t index_handler(httpd_req_t *req) {
  String html =
      String("<html><body style='background:#111;color:#eee;"
             "font-family:sans-serif;text-align:center'>")
      + "<h3>Smart Stick Camera</h3>"
      + "<img style='max-width:95%' src='http://"
      + WiFi.localIP().toString()
      + ":81/stream'></body></html>";

  httpd_resp_set_type(req, "text/html");

  return httpd_resp_send(
      req, html.c_str(), html.length());
}

// ---------- Single Image Capture ----------
static esp_err_t capture_handler(httpd_req_t *req) {
  camera_fb_t *fb = esp_camera_fb_get();

  if (!fb) {
    httpd_resp_send_500(req);
    return ESP_FAIL;
  }

  httpd_resp_set_type(req, "image/jpeg");

  httpd_resp_set_hdr(
      req, "Access-Control-Allow-Origin", "*");

  esp_err_t res = httpd_resp_send(
      req,
      (const char *)fb->buf,
      fb->len);

  esp_camera_fb_return(fb);

  return res;
}

// ---------- Live MJPEG Stream ----------
static esp_err_t stream_handler(httpd_req_t *req) {

  esp_err_t res = httpd_resp_set_type(
      req, STREAM_TYPE);

  if (res != ESP_OK) {
    return res;
  }

  char part[64];

  while (true) {

    camera_fb_t *fb = esp_camera_fb_get();

    if (!fb) {
      res = ESP_FAIL;
    } else {

      size_t hlen = snprintf(
          part,
          sizeof(part),
          STREAM_PART,
          (unsigned)fb->len);

      res = httpd_resp_send_chunk(
          req,
          STREAM_BOUNDARY,
          strlen(STREAM_BOUNDARY));

      if (res == ESP_OK) {
        res = httpd_resp_send_chunk(
            req, part, hlen);
      }

      if (res == ESP_OK) {
        res = httpd_resp_send_chunk(
            req,
            (const char *)fb->buf,
            fb->len);
      }

      esp_camera_fb_return(fb);
    }

    if (res != ESP_OK) {
      break;
    }
  }

  return res;
}

// ---------- Start HTTP Servers ----------
void startServers() {

  httpd_config_t cfg = HTTPD_DEFAULT_CONFIG();

  cfg.server_port = 80;

  httpd_uri_t index_uri = {
    "/", HTTP_GET, index_handler, NULL
  };

  httpd_uri_t capture_uri = {
    "/capture", HTTP_GET, capture_handler, NULL
  };

  if (httpd_start(&web_httpd, &cfg) == ESP_OK) {

    httpd_register_uri_handler(
        web_httpd, &index_uri);

    httpd_register_uri_handler(
        web_httpd, &capture_uri);
  }

  cfg.server_port = 81;
  cfg.ctrl_port += 1;

  httpd_uri_t stream_uri = {
    "/stream", HTTP_GET, stream_handler, NULL
  };

  if (httpd_start(&stream_httpd, &cfg) == ESP_OK) {

    httpd_register_uri_handler(
        stream_httpd, &stream_uri);
  }
}

// ---------- Setup ----------
void setup() {

  Serial.begin(115200);
  Serial.println();

  camera_config_t config;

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

#if ESP_ARDUINO_VERSION_MAJOR >= 3
  config.pin_sccb_sda = SIOD_GPIO_NUM;
  config.pin_sccb_scl = SIOC_GPIO_NUM;
#else
  config.pin_sscb_sda = SIOD_GPIO_NUM;
  config.pin_sscb_scl = SIOC_GPIO_NUM;
#endif

  config.pin_pwdn = PWDN_GPIO_NUM;
  config.pin_reset = RESET_GPIO_NUM;

  config.xclk_freq_hz = 20000000;
  config.pixel_format = PIXFORMAT_JPEG;

  // Latest frame to reduce old-frame buffering
  config.grab_mode = CAMERA_GRAB_LATEST;

  // Reduced resolution for faster transmission
  config.frame_size = FRAMESIZE_QVGA;

  config.jpeg_quality = 15;

  config.fb_count = psramFound() ? 2 : 1;

  config.fb_location = psramFound()
      ? CAMERA_FB_IN_PSRAM
      : CAMERA_FB_IN_DRAM;

  // Initialize camera
  esp_err_t err = esp_camera_init(&config);

  if (err != ESP_OK) {

    Serial.printf(
        "Camera init FAILED (0x%x). "
        "Check ribbon cable and 5V power.\n",
        err);

    return;
  }

  sensor_t *s = esp_camera_sensor_get();

  s->set_vflip(
      s, FLIP_VERTICAL ? 1 : 0);

  s->set_hmirror(
      s, MIRROR_HORIZONTAL ? 1 : 0);

  s->set_brightness(s, 1);
  s->set_contrast(s, 1);
  s->set_saturation(s, 0);

  // ---------- Wi-Fi ----------
  WiFi.mode(WIFI_STA);
  WiFi.setSleep(false);
  WiFi.persistent(true);
  WiFi.setAutoReconnect(true);

  Serial.println("Connecting to WiFi...");

  unsigned long t0 = millis();
  unsigned long lastTry = 0;

  while (WiFi.status() != WL_CONNECTED) {

    if (lastTry == 0 ||
        millis() - lastTry > 20000) {

      lastTry = millis();

      WiFi.disconnect();
      delay(100);

      WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

      Serial.print("\n[try] ");
    }

    delay(500);
    Serial.print(".");

    if (millis() - t0 > 360000) {

      Serial.println(
          "\nWiFi FAILED after 6 minutes.");

      return;
    }
  }

  Serial.println();

  startServers();

  Serial.print("Camera ready! Open: http://");
  Serial.println(WiFi.localIP());

  Serial.print("Stream URL: http://");
  Serial.print(WiFi.localIP());
  Serial.println(":81/stream");
}

// ---------- Main Loop ----------
void loop() {

  if (WiFi.status() != WL_CONNECTED) {

    WiFi.reconnect();
    delay(5000);
  }

  delay(10000);
}