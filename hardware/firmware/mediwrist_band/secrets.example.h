#pragma once

// Copy this file to secrets.h (same folder) and fill it in. secrets.h is git-ignored:
// never commit it.

// Optional: a Wi-Fi to fall back on. Networks can also be added without reflashing, from
// the band's setup page (hold BOOT for 2 s; see hardware/firmware/README.md). Delete these
// two lines to rely on the setup page only.
#define WIFI_SSID "your-wifi-name"
#define WIFI_PASSWORD "your-wifi-password"

// The MediWrist account the band reports to: the same email and password you sign in to
// the app with. The band writes under patients/<that account's uid>/.
#define ACCOUNT_EMAIL "you@example.com"
#define ACCOUNT_PASSWORD "your-app-password"
