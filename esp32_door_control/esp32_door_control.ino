#include <WiFi.h>
#include <WebServer.h>
#include <SPI.h>
#include <MFRC522.h>
#include <ESP32Servo.h>
#include <ArduinoJson.h>

const char* ssid = "INFINITUM5698-PA";
const char* password = "kY5cfk4AHd";

// IP fija para el ESP32 (mismo rango que el router INFINITUM)
IPAddress local_IP(192, 168, 1, 26);
IPAddress gateway(192, 168, 1, 1);
IPAddress subnet(255, 255, 255, 0);

#define SERVO_PIN 13
#define WINDOW1_SERVO_A 14
#define WINDOW1_SERVO_B 27. 
#define WINDOW2_SERVO_A 26
#define WINDOW2_SERVO_B 25
#define RFID_SDA 5  
#define RFID_RST 22
#define RFID_SCK 18
#define RFID_MISO 19
#define RFID_MOSI 23
#define RAIN_SENSOR_PIN 34
#define BUZZER_PIN 12
#define ARDUINO_SIGNAL_PIN 33   // NUEVO: pin que va al Arduino (pin 2)
#define DOOR_CLOSED 180
#define DOOR_OPEN 0
#define WINDOW_CLOSED_A 0
#define WINDOW_OPEN_A 90
#define WINDOW_CLOSED_B 90
#define WINDOW_OPEN_B 0
#define RAIN_THRESHOLD 2000
#define BUZZER_INTERVAL 1000

// Notas musicales para Jingle Bells
#define NOTE_C4  262
#define NOTE_D4  294
#define NOTE_E4  330
#define NOTE_F4  349
#define NOTE_G4  392
#define NOTE_A4  440
#define NOTE_B4  494
#define NOTE_C5  523
#define NOTE_D5  587
#define NOTE_E5  659
#define NOTE_F5  698
#define NOTE_G5  784

// Melodía de Jingle Bells
int melody[] = {
  NOTE_E5, NOTE_E5, NOTE_E5,
  NOTE_E5, NOTE_E5, NOTE_E5,
  NOTE_E5, NOTE_G5, NOTE_C5, NOTE_D5,
  NOTE_E5,
  NOTE_F5, NOTE_F5, NOTE_F5, NOTE_F5,
  NOTE_F5, NOTE_E5, NOTE_E5, NOTE_E5,
  NOTE_E5, NOTE_D5, NOTE_D5, NOTE_E5,
  NOTE_D5, NOTE_G5
};

int noteDurations[] = {
  250, 250, 500,
  250, 250, 500,
  250, 250, 250, 250,
  1000,
  250, 250, 250, 250,
  250, 250, 250, 125,
  125, 250, 250, 250,
  500, 500
};

const int melodyLength = 24;

// Tarjetas RFID autorizadas
byte authorizedUIDs[][4] = {
  {0x06, 0xBC, 0x0B, 0x05},
  {0xBE, 0x74, 0xDE, 0x00}
};
const int numAuthorizedCards = 2;

WebServer server(80);
Servo doorServo;
Servo window1ServoA;
Servo window1ServoB;
Servo window2ServoA;
Servo window2ServoB;
MFRC522 rfid(RFID_SDA, RFID_RST);

bool isDoorOpen = false;
bool isWindow1Open = false;
bool isWindow2Open = false;
bool relayOn = false;        // NUEVO: estado del foco (relé controlado por Arduino)
String lastRfidUID = "";
bool isRaining = false;
bool buzzerEnabled = true;
unsigned long lastBuzzerToggle = 0;
bool buzzerState = false;
unsigned long lastSensorPrint = 0;
int currentNote = 0;
unsigned long lastNoteTime = 0;
bool isPlayingNote = false;

void setupWiFi() {
  Serial.println("Configurando IP fija...");
  if (!WiFi.config(local_IP, gateway, subnet)) {
    Serial.println("Error al configurar IP fija");
  }
  Serial.println("Conectando a WiFi...");
  WiFi.begin(ssid, password);
  int attempts = 0;
  while (WiFi.status() != WL_CONNECTED && attempts < 30) {
    delay(500);
    Serial.print(".");
    attempts++;
  }
  if (WiFi.status() == WL_CONNECTED) {
    Serial.println("\nWiFi Conectado!");
    Serial.print("IP: ");
    Serial.println(WiFi.localIP());
    Serial.print("Gateway: ");
    Serial.println(WiFi.gatewayIP());
  } else {
    Serial.println("\nError al conectar WiFi");
  }
}

void setupHardware() {
  doorServo.attach(SERVO_PIN);
  doorServo.write(DOOR_CLOSED);
  window1ServoA.attach(WINDOW1_SERVO_A);
  window1ServoB.attach(WINDOW1_SERVO_B);
  window1ServoA.write(WINDOW_CLOSED_A);
  window1ServoB.write(WINDOW_CLOSED_B);
  window2ServoA.attach(WINDOW2_SERVO_A);
  window2ServoB.attach(WINDOW2_SERVO_B);
  window2ServoA.write(WINDOW_CLOSED_A);
  window2ServoB.write(WINDOW_CLOSED_B);
  Serial.println("Servos de puerta y ventanas configurados");
  SPI.begin(RFID_SCK, RFID_MISO, RFID_MOSI, RFID_SDA);
  rfid.PCD_Init();
  byte version = rfid.PCD_ReadRegister(rfid.VersionReg);
  if (version == 0x00 || version == 0xFF) {
    Serial.println("ERROR: RFID no detectado. Verifica conexiones.");
  } else {
    Serial.print("RFID RC522 inicializado. Version: 0x");
    Serial.println(version, HEX);
  }
  pinMode(RAIN_SENSOR_PIN, INPUT);
  pinMode(BUZZER_PIN, OUTPUT);
  digitalWrite(BUZZER_PIN, LOW);
  Serial.println("Sensor lluvia y zumbador configurados");
  pinMode(ARDUINO_SIGNAL_PIN, OUTPUT);   // NUEVO
  digitalWrite(ARDUINO_SIGNAL_PIN, HIGH); // foco apagado al inicio (lógica invertida)
  Serial.println("Pin de control hacia Arduino configurado");
}

bool isAuthorized(byte uid[], byte uidSize) {
  if (uidSize != 4) return false;
  for (int i = 0; i < numAuthorizedCards; i++) {
    bool match = true;
    for (int j = 0; j < 4; j++) {
      if (uid[j] != authorizedUIDs[i][j]) {
        match = false;
        break;
      }
    }
    if (match) return true;
  }
  return false;
}

String uidToString(byte uid[], byte uidSize) {
  String uidStr = "";
  for (byte i = 0; i < uidSize; i++) {
    if (uid[i] < 0x10) uidStr += "0";
    uidStr += String(uid[i], HEX);
    if (i < uidSize - 1) uidStr += ":";
  }
  uidStr.toUpperCase();
  return uidStr;
}

void openDoor() {
  doorServo.write(DOOR_OPEN);
  isDoorOpen = true;
}

void closeDoor() {
  doorServo.write(DOOR_CLOSED);
  isDoorOpen = false;
}

void openWindow1() {
  window1ServoA.write(WINDOW_OPEN_A);
  window1ServoB.write(WINDOW_OPEN_B);
  isWindow1Open = true;
}

void closeWindow1() {
  window1ServoA.write(WINDOW_CLOSED_A);
  window1ServoB.write(WINDOW_CLOSED_B);
  isWindow1Open = false;
}

void openWindow2() {
  window2ServoA.write(WINDOW_OPEN_A);
  window2ServoB.write(WINDOW_OPEN_B);
  isWindow2Open = true;
}

void closeWindow2() {
  window2ServoA.write(WINDOW_CLOSED_A);
  window2ServoB.write(WINDOW_CLOSED_B);
  isWindow2Open = false;
}

void checkRainSensor() {
  int sensorValue = analogRead(RAIN_SENSOR_PIN);
  bool rainDetected = (sensorValue > RAIN_THRESHOLD);
  if (rainDetected != isRaining) {
    isRaining = rainDetected;
    Serial.print("Lluvia: ");
    Serial.println(isRaining ? "SI" : "NO");
    
    if (isRaining) {
      // Si empieza a llover, cerrar puerta y ventanas si están abiertas
      if (isDoorOpen) {
        closeDoor();
        Serial.println("¡LLUVIA DETECTADA! Puerta cerrada automáticamente");
      }
      if (isWindow1Open) {
        closeWindow1();
        Serial.println("¡LLUVIA DETECTADA! Ventana 1 cerrada automáticamente");
      }
      if (isWindow2Open) {
        closeWindow2();
        Serial.println("¡LLUVIA DETECTADA! Ventana 2 cerrada automáticamente");
      }
    } else {
      // Si deja de llover, apagar el buzzer
      digitalWrite(BUZZER_PIN, LOW);
      buzzerState = false;
      lastBuzzerToggle = 0;
    }
  }
}

void printSensorStatus() {
  if (millis() - lastSensorPrint >= 2000) {
    Serial.print("WiFi: ");
    Serial.print(WiFi.status() == WL_CONNECTED ? "Conectado" : "Desconectado");
    Serial.print(" | IP: ");
    Serial.print(WiFi.localIP());
    Serial.print(" | Puerta: ");
    Serial.print(isDoorOpen ? "ABIERTA" : "CERRADA");
    Serial.print(" | Ventana1: ");
    Serial.print(isWindow1Open ? "ABIERTA" : "CERRADA");
    Serial.print(" | Ventana2: ");
    Serial.print(isWindow2Open ? "ABIERTA" : "CERRADA");
    Serial.print(" | RFID: ");
    Serial.print(lastRfidUID.length() > 0 ? lastRfidUID : "Sin tarjeta");
    Serial.print(" | Sensor lluvia: ");
    Serial.print(analogRead(RAIN_SENSOR_PIN));
    Serial.print(" | Lloviendo: ");
    Serial.print(isRaining ? "SI" : "NO");
    Serial.print(" | Alarma: ");
    Serial.print(buzzerEnabled ? "ON" : "OFF");
    Serial.print(" | Foco/Relé: ");
    Serial.println(relayOn ? "ENCENDIDO" : "APAGADO");
    lastSensorPrint = millis();
  }
}

void manageBuzzer() {
  if (!isRaining || !buzzerEnabled) {
    if (isPlayingNote) {
      noTone(BUZZER_PIN);
      isPlayingNote = false;
      currentNote = 0;
      lastNoteTime = 0;
    }
    return;
  }

  unsigned long currentTime = millis();
  if (!isPlayingNote) {
    // Iniciar nueva nota
    tone(BUZZER_PIN, melody[currentNote]);
    isPlayingNote = true;
    lastNoteTime = currentTime;
  } else {
    // Verificar si terminó la duración de la nota actual
    if (currentTime - lastNoteTime >= noteDurations[currentNote]) {
      noTone(BUZZER_PIN);
      isPlayingNote = false;
      
      // Avanzar a la siguiente nota
      currentNote++;
      
      // Si terminó la melodía, reiniciar después de pausa
      if (currentNote >= melodyLength) {
        currentNote = 0;
        delay(1000); // Pausa de 1 segundo entre repeticiones
      } else {
        delay(50); // Pequeña pausa entre notas
      }
    }
  }
}

void checkRFID() {
  if (!rfid.PICC_IsNewCardPresent()) return;
  if (!rfid.PICC_ReadCardSerial()) return;
  
  String uid = uidToString(rfid.uid.uidByte, rfid.uid.size);
  Serial.print("Tarjeta detectada: ");
  Serial.println(uid);
  
  if (isAuthorized(rfid.uid.uidByte, rfid.uid.size)) {
    lastRfidUID = uid;
    Serial.println("Acceso AUTORIZADO");
    
    // Alternar puerta
    if (isDoorOpen) {
      closeDoor();
      Serial.println("Puerta CERRADA");
    } else {
      openDoor();
      Serial.println("Puerta ABIERTA");
    }
  } else {
    Serial.println("Acceso DENEGADO");
  }
  
  rfid.PICC_HaltA();
  rfid.PCD_StopCrypto1();
}

void addCorsHeaders() {
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.sendHeader("Access-Control-Allow-Methods", "GET, POST, OPTIONS");
  server.sendHeader("Access-Control-Allow-Headers", "Content-Type");
}

void handleOptions() {
  addCorsHeaders();
  server.send(204);
}

void handleStatus() {
  addCorsHeaders();
  StaticJsonDocument<512> doc;
  doc["door"] = isDoorOpen ? "open" : "closed";
  doc["doorOpen"] = isDoorOpen;
  doc["window1Open"] = isWindow1Open;
  doc["window2Open"] = isWindow2Open;
  doc["isRaining"] = isRaining;
  doc["buzzerEnabled"] = buzzerEnabled;
  doc["rainSensorValue"] = analogRead(RAIN_SENSOR_PIN);
  doc["connected"] = true;
  doc["lastRfid"] = lastRfidUID;
  doc["relayOn"] = relayOn;   // NUEVO: estado del foco
  String response;
  serializeJson(doc, response);
  server.send(200, "application/json", response);
}

void handleDoor() {
  addCorsHeaders();
  if (server.hasArg("plain")) {
    StaticJsonDocument<100> doc;
    deserializeJson(doc, server.arg("plain"));
    String action = doc["action"].as<String>();
    if (action == "open") {
      openDoor();
    } else if (action == "close") {
      closeDoor();
    } else if (action == "toggle") {
      if (isDoorOpen) {
        closeDoor();
      } else {
        openDoor();
      }
    }
    StaticJsonDocument<100> res;
    res["door"] = isDoorOpen ? "open" : "closed";
    res["doorOpen"] = isDoorOpen;
    res["success"] = true;
    String response;
    serializeJson(res, response);
    server.send(200, "application/json", response);
    return;
  }
  server.send(400, "application/json", "{\"error\":\"Invalid request\"}");
}

void handleWindow1() {
  addCorsHeaders();
  if (server.hasArg("plain")) {
    StaticJsonDocument<100> doc;
    deserializeJson(doc, server.arg("plain"));
    String action = doc["action"].as<String>();
    if (action == "open") {
      openWindow1();
    } else if (action == "close") {
      closeWindow1();
    } else if (action == "toggle") {
      if (isWindow1Open) {
        closeWindow1();
      } else {
        openWindow1();
      }
    }
    StaticJsonDocument<100> res;
    res["window1Open"] = isWindow1Open;
    res["success"] = true;
    String response;
    serializeJson(res, response);
    server.send(200, "application/json", response);
    return;
  }
  server.send(400, "application/json", "{\"error\":\"Invalid request\"}");
}

void handleWindow2() {
  addCorsHeaders();
  if (server.hasArg("plain")) {
    StaticJsonDocument<100> doc;
    deserializeJson(doc, server.arg("plain"));
    String action = doc["action"].as<String>();
    if (action == "open") {
      openWindow2();
    } else if (action == "close") {
      closeWindow2();
    } else if (action == "toggle") {
      if (isWindow2Open) {
        closeWindow2();
      } else {
        openWindow2();
      }
    }
    StaticJsonDocument<100> res;
    res["window2Open"] = isWindow2Open;
    res["success"] = true;
    String response;
    serializeJson(res, response);
    server.send(200, "application/json", response);
    return;
  }
  server.send(400, "application/json", "{\"error\":\"Invalid request\"}");
}

void handleBuzzer() {
  addCorsHeaders();
  if (server.hasArg("plain")) {
    StaticJsonDocument<100> doc;
    deserializeJson(doc, server.arg("plain"));
    String action = doc["action"].as<String>();
    if (action == "enable") {
      buzzerEnabled = true;
    } else if (action == "disable") {
      buzzerEnabled = false;
      digitalWrite(BUZZER_PIN, LOW);
      buzzerState = false;
    } else if (action == "toggle") {
      buzzerEnabled = !buzzerEnabled;
      if (!buzzerEnabled) {
        digitalWrite(BUZZER_PIN, LOW);
        buzzerState = false;
      }
    }
    StaticJsonDocument<150> res;
    res["buzzerEnabled"] = buzzerEnabled;
    res["isRaining"] = isRaining;
    res["success"] = true;
    String response;
    serializeJson(res, response);
    server.send(200, "application/json", response);
    return;
  }
  server.send(400, "application/json", "{\"error\":\"Invalid request\"}");
}

// NUEVO: handler para el foco / relé (Arduino)
void handleRelay() {
  addCorsHeaders();
  if (server.hasArg("plain")) {
    StaticJsonDocument<100> doc;
    DeserializationError err = deserializeJson(doc, server.arg("plain"));
    if (err) {
      server.send(400, "application/json", "{\"error\":\"JSON invalido\"}");
      return;
    }

    String action = doc["action"].as<String>();
    if (action == "on") {
      digitalWrite(ARDUINO_SIGNAL_PIN, LOW);  // LOW = relé activado
      relayOn = true;
    } else if (action == "off") {
      digitalWrite(ARDUINO_SIGNAL_PIN, HIGH); // HIGH = relé desactivado
      relayOn = false;
    } else if (action == "toggle") {
      relayOn = !relayOn;
      digitalWrite(ARDUINO_SIGNAL_PIN, relayOn ? LOW : HIGH); // invertido
    } else {
      server.send(400, "application/json", "{\"error\":\"Accion invalida\"}");
      return;
    }

    StaticJsonDocument<100> res;
    res["relayOn"] = relayOn;
    res["success"] = true;
    String response;
    serializeJson(res, response);
    server.send(200, "application/json", response);
    return;
  }

  server.send(400, "application/json", "{\"error\":\"Invalid request\"}");
}

void handleRoot() {
  addCorsHeaders();
  server.send(200, "text/plain", "ESP32 Smart Home API - Usa la app movil");
}

void setupServer() {
  server.on("/", HTTP_GET, handleRoot);
  server.on("/status", HTTP_GET, handleStatus); // Estado completo
  server.on("/status", HTTP_OPTIONS, handleOptions);

  server.on("/door", HTTP_POST, handleDoor); // Control puerta
  server.on("/door", HTTP_OPTIONS, handleOptions);

  server.on("/window1", HTTP_POST, handleWindow1); // Control ventana 1
  server.on("/window1", HTTP_OPTIONS, handleOptions);
  server.on("/window2", HTTP_POST, handleWindow2); // Control ventana 2
  server.on("/window2", HTTP_OPTIONS, handleOptions);

  server.on("/buzzer", HTTP_POST, handleBuzzer); // Silenciar alarma
  server.on("/buzzer", HTTP_OPTIONS, handleOptions);

  server.on("/relay", HTTP_POST, handleRelay);   // NUEVO: control del foco/relé
  server.on("/relay", HTTP_OPTIONS, handleOptions);

  server.begin();
}

void setup() {
  Serial.begin(115200);
  Serial.println("\n=== ESP32 Smart Home ===");
  setupWiFi();
  setupHardware();
  setupServer();
  Serial.println("Servidor web iniciado");
  Serial.println("Sistema listo!");
}

void checkWiFiConnection() {
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("WiFi desconectado. Intentando reconectar...");
    WiFi.disconnect();
    WiFi.begin(ssid, password);
    int attempts = 0;
    while (WiFi.status() != WL_CONNECTED && attempts < 20) {
      delay(500);
      Serial.print(".");
      attempts++;
    }
    if (WiFi.status() == WL_CONNECTED) {
      Serial.println("\nWiFi reconectado!");
      Serial.print("IP: ");
      Serial.println(WiFi.localIP());
    } else {
      Serial.println("\nError en reconexion");
    }
  }
}

void loop() {
  static unsigned long lastWiFiCheck = 0;
  
  // Verificar WiFi cada 30 segundos
  if (millis() - lastWiFiCheck >= 30000) {
    checkWiFiConnection();
    lastWiFiCheck = millis();
  }
  
  server.handleClient();
  checkRFID();
  checkRainSensor();
  manageBuzzer();
  printSensorStatus();
  delay(10);
}
