#pragma once
#include <Arduino.h>
#include <HTTPClient.h>
#include <WiFiClientSecure.h>

// Firebase over its REST API: Auth signs the band in as the MediWrist account, then
// Realtime Database reads and writes go to patients/<uid>/... with that ID token.
// Plain HTTPS keeps the firmware free of a Firebase library and its version churn.
class FirebaseRest {
 public:
  bool signIn();                        // the linked account's email + password (account.h)
  bool ready() const { return !idToken_.isEmpty(); }
  // The last sign-in failed because Firebase refused the email or password (not because the
  // network or Firebase was down): retrying won't help until the account is re-linked.
  bool credentialsRejected() const { return rejected_; }
  const String &uid() const { return uid_; }

  // path is relative to patients/<uid>/, e.g. "current_vitals". Returns the HTTP
  // status (200 is success) or a negative HTTPClient error.
  int patch(const String &path, const String &json);
  int post(const String &path, const String &json);
  int get(const String &path, String &body);

  // {".sv":"timestamp"}: the database fills in its own clock, as the app does.
  static constexpr const char *kServerTime = "{\".sv\":\"timestamp\"}";

 private:
  bool refresh();
  bool tokenFresh() const;
  int request(const char *method, const String &path, const String &json, String *body);
  int authPost(const String &url, const char *contentType, const String &payload, String &response);

  String idToken_, refreshToken_, uid_;
  uint32_t tokenAtMs_ = 0;
  uint32_t tokenLifeMs_ = 0;
  WiFiClientSecure dbTls_;
  HTTPClient db_;
  bool dbTlsReady_ = false;
  bool rejected_ = false;
};
