const {onValueUpdated} = require("firebase-functions/v2/database");
const {logger} = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

// Must match your actual RTDB instance name — the part before
// "-default-rtdb" in your database URL
// (https://mediwrist-f35e9-default-rtdb.asia-southeast1.firebasedatabase.app)
const DB_INSTANCE = "mediwrist-f35e9-default-rtdb";

/**
 * Watches every patient's deviceStatus directly in the database —
 * independent of whether the patient's phone app is open, backgrounded,
 * or fully force-closed. This is what closes the one gap the in-app
 * foreground service couldn't: it runs on Google's servers, not on the
 * user's device, so it always fires.
 */
exports.notifyOnFallDetected = onValueUpdated(
  {
    ref: "/patients/{uid}/current_vitals/deviceStatus",
    instance: DB_INSTANCE,
  },
  async (event) => {
    const uid = event.params.uid;
    const before = event.data.before.val();
    const after = event.data.after.val();

    // Only act on the crossing INTO Danger — not every update while it
    // stays Danger, and not when it clears back to Safe.
    if (before === "Danger" || after !== "Danger") {
      return null;
    }

    // Uses the project's single default RTDB instance — no need to
    // specify a custom URL here, which avoids pulling in firebase-admin's
    // heavier "database-compat" layer (that layer has a known dependency
    // resolution issue with @firebase/app in some npm installs).
    const db = admin.database();

    try {
      const [profileSnap, tokenSnap] = await Promise.all([
        db.ref(`patients/${uid}/profile`).get(),
        db.ref(`patients/${uid}/fcm_token`).get(),
      ]);

      const profile = profileSnap.val() || {};
      const token = tokenSnap.val();
      const patientName = profile.name || "Patient";

      if (!token) {
        logger.warn(`No fcm_token for patient ${uid} — cannot send server-side fall alert.`);
        return null;
      }

      await admin.messaging().send({
        token,
        notification: {
          title: `Fall Detected — ${patientName}`,
          body: "Open MediWrist immediately to respond, or call the patient directly.",
        },
        android: {
          priority: "high",
          notification: {
            channelId: "fall_alerts",
            sound: "default",
          },
        },
      });

      // Real audit trail entry, written server-side — the Admin SDK
      // bypasses RTDB rules entirely, so this always succeeds regardless
      // of client-side auth state.
      await db.ref("audit_log").push({
        type: "ALERT",
        message: `Server-side fall notification sent for ${patientName} (uid: ${uid}) — triggered independently of app state`,
        timestamp: admin.database.ServerValue.TIMESTAMP,
      });

      logger.info(`Fall notification sent for patient ${uid}`);
      return null;
    } catch (error) {
      logger.error(`Failed to send fall notification for ${uid}:`, error);
      return null;
    }
  },
);