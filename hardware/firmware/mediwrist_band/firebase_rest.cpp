#include "firebase_rest.h"

#include <ArduinoJson.h>

#include "config.h"
#include "root_ca.h"
#include "secrets.h"

namespace {
constexpr uint32_t kRefreshEarlyMs = 5 * 60 * 1000;   // renew 5 minutes before the hour runs out
}

bool FirebaseRest::authPost(const String &url, const char *contentType, const String &payload, String &response) {
  WiFiClientSecure tls;
  tls.setCACert(GOOGLE_ROOT_CA);
  HTTPClient http;
  if (!http.begin(tls, url)) return false;
  http.addHeader("Content-Type", contentType);
  http.setTimeout(10000);
  const int code = http.POST(payload);
  response = http.getString();
  http.end();
  if (code != 200) {
    // Auth errors name the problem ("INVALID_LOGIN_CREDENTIALS", "EMAIL_NOT_FOUND"…).
    Serial.printf("Firebase sign-in failed: HTTP %d %s\n", code, response.substring(0, 200).c_str());
    return false;
  }
  return true;
}

bool FirebaseRest::signIn() {
  JsonDocument req;
  req["email"] = ACCOUNT_EMAIL;
  req["password"] = ACCOUNT_PASSWORD;
  req["returnSecureToken"] = true;
  String payload, response;
  serializeJson(req, payload);
  if (!authPost(String("https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=") +
                    FIREBASE_API_KEY,
                "application/json", payload, response))
    return false;

  JsonDocument doc;
  if (deserializeJson(doc, response)) return false;
  idToken_ = doc["idToken"].as<String>();
  refreshToken_ = doc["refreshToken"].as<String>();
  uid_ = doc["localId"].as<String>();
  tokenLifeMs_ = (uint32_t)atol(doc["expiresIn"] | "3600") * 1000;
  tokenAtMs_ = millis();
  Serial.printf("Signed in, writing to patients/%s\n", uid_.c_str());
  return ready();
}

bool FirebaseRest::refresh() {
  String response;
  if (!authPost(String("https://securetoken.googleapis.com/v1/token?key=") + FIREBASE_API_KEY,
                "application/x-www-form-urlencoded", "grant_type=refresh_token&refresh_token=" + refreshToken_,
                response))
    return signIn();
  JsonDocument doc;
  if (deserializeJson(doc, response)) return signIn();
  idToken_ = doc["id_token"].as<String>();
  refreshToken_ = doc["refresh_token"].as<String>();
  tokenLifeMs_ = (uint32_t)atol(doc["expires_in"] | "3600") * 1000;
  tokenAtMs_ = millis();
  return ready();
}

bool FirebaseRest::tokenFresh() const {
  return ready() && millis() - tokenAtMs_ < tokenLifeMs_ - kRefreshEarlyMs;
}

int FirebaseRest::request(const char *method, const String &path, const String &json, String *body) {
  if (!tokenFresh() && !refresh()) return -1;
  if (!dbTlsReady_) {
    dbTls_.setCACert(GOOGLE_ROOT_CA);
    db_.setReuse(true);   // keep one TLS connection open: a new handshake costs about a second
    db_.setTimeout(10000);
    dbTlsReady_ = true;
  }
  for (int attempt = 0; attempt < 2; attempt++) {
    const String url = String("https://") + FIREBASE_DB_HOST + "/patients/" + uid_ + "/" + path +
                       ".json?auth=" + idToken_;
    if (!db_.begin(dbTls_, url)) return -1;
    db_.addHeader("Content-Type", "application/json");
    const int code = strcmp(method, "GET") == 0 ? db_.GET() : db_.sendRequest(method, json);
    String response = db_.getString();
    db_.end();
    if (body) *body = response;
    if (code == 401 && attempt == 0 && refresh()) continue;   // token revoked or expired early
    if (code != 200) Serial.printf("%s %s: HTTP %d %s\n", method, path.c_str(), code, response.substring(0, 160).c_str());
    return code;
  }
  return 401;
}

int FirebaseRest::patch(const String &path, const String &json) { return request("PATCH", path, json, nullptr); }
int FirebaseRest::post(const String &path, const String &json) { return request("POST", path, json, nullptr); }
int FirebaseRest::get(const String &path, String &body) { return request("GET", path, "", &body); }
