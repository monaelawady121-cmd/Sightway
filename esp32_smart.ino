/*
  كود المشروع (مسافة + مياه + SOS + بازر + موتور اهتزاز + رسالة تليجرام بالموقع)
  المكتبة المطلوبة: TinyGPSPlus (by Mikal Hart)
*/
#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <TinyGPSPlus.h>
// ===== إضافة البلوتوث =====
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLE2902.h>

// ========== ✏️ غيّري البيانات دي بس ==========
const char* WIFI_SSID = "WE_1F8D60";
const char* WIFI_PASS = "Sara112004@";
const char* BOT_TOKEN = "9078949657:AAFkU_fqLXufT5q9Y8NFvtnv7ZgpEXg_4-c";
const char* CHAT_IDS[] = { "5559570112" };   // لأكتر من شخص: { "111", "222" }
// =============================================

const int TRIG_PIN = 26, ECHO_PIN = 27;
const int WATER_PWR = 32, WATER_SENSOR_PIN = 34;
const int BUZZER_PIN = 13, SOS_PIN = 33, MOTOR_PIN = 25;
const int GPS_RX = 16, GPS_TX = 17;   // GPS TX -> 16  ،  GPS RX -> 17

// ⚠️ إعدادات المسافات
const int READ_LIMIT = 150;
const int DANGER_DISTANCE = 50;

// إعدادات حساسية المياه
const int   WATER_RISE = 1000;
const int   WATER_MIN  = 600;
const float WATER_DROP = 0.65;
const int   WATER_DRY  = 300;
const unsigned long WATER_CONFIRM_MS = 1500;

float baseline = 0;
int peak = 0;
bool wet = false;
unsigned long riseStart = 0;

// الـ SOS والـ GPS
TinyGPSPlus gps;
HardwareSerial gpsSerial(2);
volatile bool sosFlag = false;     // بيتسجل حتى لو الكود مشغول
bool sosPending = false;           // في رسالة لسه ما اتبعتتش
unsigned long lastSosTime = 0, lastTry = 0;
const int CHAT_COUNT = sizeof(CHAT_IDS) / sizeof(CHAT_IDS[0]);
bool delivered[CHAT_COUNT];        // مين وصلته الرسالة

// ===== إضافة البلوتوث =====
// لازم نفس الأرقام دي تبقى في الأبلكيشن
#define SERVICE_UUID "6e400001-b5a3-f393-e0a9-e50e24dcca9e"
#define DATA_UUID    "6e400003-b5a3-f393-e0a9-e50e24dcca9e"
BLECharacteristic* dataChar;
bool phoneConnected = false;

class ServerEvents : public BLEServerCallbacks {
  void onConnect(BLEServer*) { phoneConnected = true; }
  void onDisconnect(BLEServer*) {
    phoneConnected = false;
    BLEDevice::startAdvertising();   // استنى الموبايل يرجع يتصل
  }
};

void setupBLE() {
  BLEDevice::init("BlindStick");
  BLEServer* server = BLEDevice::createServer();
  server->setCallbacks(new ServerEvents());
  BLEService* service = server->createService(SERVICE_UUID);
  dataChar = service->createCharacteristic(DATA_UUID, BLECharacteristic::PROPERTY_NOTIFY);
  dataChar->addDescriptor(new BLE2902());
  service->start();
  BLEAdvertising* adv = BLEDevice::getAdvertising();
  adv->addServiceUUID(SERVICE_UUID);
  adv->setScanResponse(true);
  BLEDevice::startAdvertising();
}

// الرسالة: D = المسافة (-1 مفيش) ، W = مية ، S = طوارئ
void sendToPhone(long dist, bool water, bool sos) {
  if (!phoneConnected) return;
  char msg[20];
  snprintf(msg, sizeof(msg), "D:%ld,W:%d,S:%d", dist, water, sos);
  dataChar->setValue((uint8_t*)msg, strlen(msg));
  dataChar->notify();
}

void IRAM_ATTR onSOS() { sosFlag = true; }

void vibrate(int duration) {
  digitalWrite(MOTOR_PIN, HIGH);
  delay(duration);
  digitalWrite(MOTOR_PIN, LOW);
}

int readWater() {
  digitalWrite(WATER_PWR, HIGH);
  delay(10);
  long sum = 0;
  for (int i = 0; i < 5; i++) sum += analogRead(WATER_SENSOR_PIN);
  digitalWrite(WATER_PWR, LOW);
  return sum / 5;
}

void readGPS() {
  while (gpsSerial.available()) gps.encode(gpsSerial.read());
}

String buildMessage() {
  readGPS();
  String msg = "🚨 طوارئ: تم الضغط على زرار SOS";   // \\n = سطر جديد
  if (gps.location.isValid()) {
    if (gps.location.age() > 10000) msg += "\\nآخر موقع معروف:";
    else msg += "\\nالموقع:";
    msg += "\\nhttps://maps.google.com/?q=";
    msg += String(gps.location.lat(), 6) + "," + String(gps.location.lng(), 6);
  } else {
    // موقع ثابت من المحاكاة، غيّري الأرقام لو حابة
    msg += "\\nموقع ثابت للتجربة (مش مكانها الحالي):";
    msg += "\\nhttps://maps.google.com/?q=30.05620,31.31800";
  }
  return msg;
}

bool sendTelegram(const char* chatId, const String& msg) {
  WiFiClientSecure client;
  client.setInsecure();
  HTTPClient https;
  https.setTimeout(8000);
  String url = String("https://api.telegram.org/bot") + BOT_TOKEN + "/sendMessage";
  if (!https.begin(client, url)) return false;
  https.addHeader("Content-Type", "application/json");
  String body = String("{\"chat_id\":\"") + chatId + "\",\"text\":\"" + msg + "\"}";
  int code = https.POST(body);
  https.end();
  Serial.printf("\nTelegram code = %d\n", code);
  return code == 200;
}

void sendPendingSOS() {
  if (!sosPending || millis() - lastTry < 5000) return;
  if (WiFi.status() != WL_CONNECTED) {
    lastTry = millis();
    Serial.println("\nمفيش WiFi.. هحاول تاني");
    WiFi.reconnect();
    return;
  }
  String msg = buildMessage();
  bool allSent = true;
  for (int i = 0; i < CHAT_COUNT; i++) {
    if (!delivered[i]) delivered[i] = sendTelegram(CHAT_IDS[i], msg);
    if (!delivered[i]) allSent = false;
  }
  lastTry = millis();
  if (allSent) {
    sosPending = false;
    Serial.println("✅ الرسالة اتبعتت");
    // نغمتين + هزتين = الرسالة وصلت
    for (int i = 0; i < 2; i++) {
      tone(BUZZER_PIN, 2000); vibrate(150); noTone(BUZZER_PIN); delay(150);
    }
  }
}

void setup() {
  Serial.begin(115200);

  pinMode(TRIG_PIN, OUTPUT); digitalWrite(TRIG_PIN, LOW);
  pinMode(ECHO_PIN, INPUT);
  pinMode(WATER_PWR, OUTPUT); digitalWrite(WATER_PWR, LOW);
  pinMode(WATER_SENSOR_PIN, INPUT);
  pinMode(BUZZER_PIN, OUTPUT); digitalWrite(BUZZER_PIN, LOW);
  pinMode(SOS_PIN, INPUT_PULLUP);
  pinMode(MOTOR_PIN, OUTPUT); digitalWrite(MOTOR_PIN, LOW);

  gpsSerial.setRxBufferSize(2048);
  gpsSerial.begin(9600, SERIAL_8N1, GPS_RX, GPS_TX);

  setupBLE();   // إضافة البلوتوث

  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASS);
  Serial.print("\nConnecting WiFi");
  unsigned long start = millis();
  while (WiFi.status() != WL_CONNECTED && millis() - start < 15000) {
    delay(500); Serial.print(".");
  }
  Serial.println(WiFi.status() == WL_CONNECTED ? " Connected ✅" : " Failed ❌");

  Serial.println("=== FULL TEST ===");
  baseline = readWater();
  Serial.printf("Water baseline = %d (start DRY)\n", (int)baseline);
  delay(700);

  attachInterrupt(digitalPinToInterrupt(SOS_PIN), onSOS, FALLING);
  sosFlag = false;
}

void loop() {
  readGPS();

  // 1. المسافة
  digitalWrite(TRIG_PIN, LOW);  delayMicroseconds(2);
  digitalWrite(TRIG_PIN, HIGH); delayMicroseconds(10);
  digitalWrite(TRIG_PIN, LOW);
  unsigned long us = pulseIn(ECHO_PIN, HIGH, 30000);

  long cm = 0;
  bool showDistance = false;
  if (us != 0) {
    cm = us / 58;
    if (cm <= READ_LIMIT) {
      showDistance = true;
      Serial.printf("OBJECT at %ld cm", cm);
    }
  }

  // 2. الماية
  int v = readWater();
  if (!wet) {
    bool rising = (v - baseline > WATER_RISE) && (v > WATER_MIN);
    if (rising) {
      if (riseStart == 0) riseStart = millis();
      if (millis() - riseStart >= WATER_CONFIRM_MS) {
        wet = true; peak = v;
        Serial.print("  |  >>> WATER DETECTED");
      }
    } else {
      riseStart = 0;
      if (v < baseline) baseline = v;
      else baseline += (v - baseline) * 0.01;
    }
  } else {
    if (v > peak) peak = v;
    if (v < peak * WATER_DROP || v < WATER_DRY) {
      wet = false; baseline = v; riseStart = 0;
      Serial.print("  |  >>> WATER REMOVED");
    }
  }

  if (showDistance) {
    Serial.printf("  |  Water=%d base=%d peak=%d %s", v, (int)baseline, peak, wet ? "WET" : "dry");
  }

  // 3. التنبيهات
  bool pressed = sosFlag;
  sosFlag = false;
  bool sos = pressed || (digitalRead(SOS_PIN) == LOW);

  // رسالة واحدة كل 10 ثواني على الأكتر
  if (sos && !sosPending && (lastSosTime == 0 || millis() - lastSosTime > 10000)) {
    sosPending = true;
    lastSosTime = millis();
    lastTry = millis() - 5000;   // ابعت فوراً
    for (int i = 0; i < CHAT_COUNT; i++) delivered[i] = false;
  }

  sendToPhone(showDistance ? cm : -1, wet, sos);   // إضافة البلوتوث

  if (sos) {
    Serial.print("  |  🚨 SOS PRESSED! 🚨");
    digitalWrite(MOTOR_PIN, HIGH);
    tone(BUZZER_PIN, 1000); delay(200); noTone(BUZZER_PIN); delay(100);
    tone(BUZZER_PIN, 1500); delay(200); noTone(BUZZER_PIN);
    digitalWrite(MOTOR_PIN, LOW);
  }
  else if (wet) {
    Serial.print("  |  💧 WATER ALERT!");
    vibrate(400); delay(100); vibrate(400);
    tone(BUZZER_PIN, 800); delay(200); noTone(BUZZER_PIN);
  }
  else if (showDistance && cm < DANGER_DISTANCE) {
    Serial.printf("  |  ⚠️ احذر يوجد عائق علي بعد %ld سم ⚠️", cm);
    vibrate(300);
    tone(BUZZER_PIN, 600); delay(100); noTone(BUZZER_PIN);
  }
  else {
    noTone(BUZZER_PIN);
    digitalWrite(MOTOR_PIN, LOW);
  }

  sendPendingSOS();

  if (showDistance || sos || wet) {
    Serial.println();
  }

  delay(300);
}