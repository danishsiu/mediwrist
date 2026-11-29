#pragma once

// Copy this file to secrets.h (same folder) and fill it in. secrets.h is git-ignored:
// never commit it. Everything here is optional: Wi-Fi and the account can both be set
// from the band's setup page instead (hold BOOT for 2 s; see hardware/firmware/README.md).

// A Wi-Fi to fall back on. Delete these two lines to rely on the setup page only.
#define WIFI_SSID "your-wifi-name"
#define WIFI_PASSWORD "your-wifi-password"

// A MediWrist account to report to until one is linked from the setup page: the email and
// password the caregiver signs in to the app with. Once the setup page has linked (or
// unlinked) an account, this one is no longer used. Delete these lines to link from the page.
#define ACCOUNT_EMAIL "you@example.com"
#define ACCOUNT_PASSWORD "your-app-password"
