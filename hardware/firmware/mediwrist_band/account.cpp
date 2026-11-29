#include "account.h"

#include <Preferences.h>

#if __has_include("secrets.h")
#include "secrets.h"
#endif
#ifndef ACCOUNT_EMAIL
#define ACCOUNT_EMAIL ""
#define ACCOUNT_PASSWORD ""
#endif

namespace account {
namespace {

String email_, password_, problem_;
uint32_t restartAt = 0;

bool placeholder(const char *e) { return strlen(e) == 0 || String(e) == "you@example.com"; }

void store(const String &e, const String &p) {
  Preferences prefs;
  prefs.begin("account", false);
  prefs.putBool("set", true);   // from now on flash decides, even when it says "none"
  prefs.putString("email", e);
  prefs.putString("pass", p);
  prefs.end();
}

}  // namespace

void begin() {
  Preferences prefs;
  prefs.begin("account", true);
  const bool set = prefs.getBool("set", false);
  if (set) {
    email_ = prefs.getString("email", "");
    password_ = prefs.getString("pass", "");
  }
  prefs.end();
  if (!set && !placeholder(ACCOUNT_EMAIL)) {
    email_ = ACCOUNT_EMAIL;
    password_ = ACCOUNT_PASSWORD;
  }
  if (linked())
    Serial.printf("Account: %s%s\n", email_.c_str(), set ? "" : " (from secrets.h)");
  else
    Serial.println("Account: none linked yet (link one from the setup page)");
}

bool linked() { return !email_.isEmpty() && !password_.isEmpty(); }
const String &email() { return email_; }
const String &password() { return password_; }

void link(const String &e, const String &p) {
  store(e, p);
  Serial.printf("Account %s linked from the setup page; restarting\n", e.c_str());
  restartAt = millis() + 2000;   // let the reply reach the phone first
}

void unlink() {
  store("", "");
  Serial.println("Account unlinked from the setup page; restarting");
  restartAt = millis() + 2000;
}

bool restartDue() { return restartAt && (long)(millis() - restartAt) >= 0; }

void setProblem(const String &why) { problem_ = why; }
const String &problem() { return problem_; }

}  // namespace account
