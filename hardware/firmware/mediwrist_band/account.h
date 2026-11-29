#pragma once
#include <Arduino.h>

// The MediWrist account the band reports to, linked from its setup page and kept in flash,
// so the same band can be handed to a new account without reflashing. The band writes
// under patients/<that account's uid>/. Until the setup page has linked or unlinked an
// account, the one in secrets.h (if any) is used, so a band flashed before this keeps working.
namespace account {

void begin();
bool linked();
const String &email();
const String &password();

// Both restart the band soon after, so nothing from the old account carries over.
void link(const String &email, const String &password);
void unlink();
bool restartDue();

// Why the last sign-in was refused ("wrong email or password"…), for the setup page.
void setProblem(const String &why);
const String &problem();

}  // namespace account
