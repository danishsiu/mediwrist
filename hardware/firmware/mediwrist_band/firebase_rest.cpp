#include "firebase_rest.h"

#include <ArduinoJson.h>

#include "account.h"
#include "config.h"
#include "root_ca.h"

namespace {
constexpr uint32_t kRefreshEarlyMs = 5 * 60 * 1000;   // renew 5 minutes before the hour runs out
}

int FirebaseRest::authPost(const String &url, const char *contentType, const String &payload, String &response) {
  WiFiClientSecure tls;
  tls.setCACert(GOOGLE_ROOT_CA);
  HTTPClient http;
  if (!http.begin(tls, url)) return -1;
  http.addHeader("Content-Type", contentType);
  http.setTimeout(10000);
  const int code = http.POST(payload);
  response = http.getString();
  http.end();
  // Auth errors name the problem ("INVALID_LOGIN_CREDENTIALS", "EMAIL_NOT_FOUND"…).
  if (code != 200) Serial.printf("Firebase sign-in failed: HTTP %d %s\n", code, response.substring(0, 200).c_str());
  return code;
}

namespace {
// Firebase's refusal, in words a caregiver can act on; nullptr when it isn't the account's
// fault (a network error, Firebase busy) and a retry may well work.
const char *refusalWord(const String &response) {
  if (response.indexOf("INVALID_LOGIN_CREDENTIALS") >= 0 || response.indexOf("INVALID_PASSWORD") >= 0 ||
      response.indexOf("EMAIL_NOT_FOUND") >= 0)
    return "wrong email or password";
  if (response.indexOf("INVALID_EMAIL") >= 0) return "that isn't an email address";
  if (response.indexOf("USER_DISABLED") >= 0) return "this account has been disabled";
  return nullptr;
}
}  // namespace

bool FirebaseRest::signIn() {
  idToken_ = "";
  if (!account::linked()) return false;
  JsonDocument req;
  req["email"] = account::email();
  req["password"] = account::password();
  req["returnSecureToken"] = true;
  String payload, response;
  serializeJson(req, payload);
  const int code = authPost(
      String("https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=") + FIREBASE_API_KEY,
      "application/json", payload, response);
  const char *refused = code == 400 ? refusalWord(response) : nullptr;
  rejected_ = refused != nullptr;
  if (refused) account::setProblem(refused);
  if (code != 200) return false;

  JsonDocument doc;
  if (deserializeJson(doc, response)) return false;
  idToken_ = doc["idToken"].as<String>();
  refreshToken_ = doc["refreshToken"].as<String>();
  uid_ = doc["localId"].as<String>();
  tokenLifeMs_ = (uint32_t)atol(doc["expiresIn"] | "3600") * 1000;
  tokenAtMs_ = millis();
  account::setProblem("");
  Serial.printf("Signed in as %s, writing to patients/%s\n", account::email().c_str(), uid_.c_str());
  return ready();
}

bool FirebaseRest::refresh() {
  String response;
  // A refused refresh (the password was changed, the account deleted) falls back to signing in
  // again, which says whether the linked email and password still work.
  if (authPost(String("https://securetoken.googleapis.com/v1/token?key=") + FIREBASE_API_KEY,
               "application/x-www-form-urlencoded", "grant_type=refresh_token&refresh_token=" + refreshToken_,
               response) != 200)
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
