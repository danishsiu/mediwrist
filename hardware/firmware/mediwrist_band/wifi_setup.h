#pragma once
#include <Arduino.h>

// Wi-Fi and the linked account (account.h) without reflashing. The band remembers up to five networks (in flash, newest first)
// and joins the strongest one it can see; the network in secrets.h, if any, is the last
// resort. When it can't join any of them for a minute, or when BOOT is held for 2 s, it
// opens its own setup network ("MediWrist-XXXX"): join it from a phone and a page opens
// where you pick the new Wi-Fi and type its password.
namespace wifisetup {

void begin();
// Call every loop. Keeps the band joined (or runs the setup page); true while online.
bool online();
bool portalOpen();
// Opens the setup network from outside, e.g. when no account is linked or its sign-in was refused.
void openSetup(const char *why);
// "MediWrist-XXXX": the setup network's name, sent to the app so it can say which Wi-Fi to join.
const String &networkName();

}  // namespace wifisetup
