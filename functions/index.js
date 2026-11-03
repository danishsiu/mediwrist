const {onValueUpdated, onValueWritten} = require("firebase-functions/v2/database");
const {onSchedule} = require("firebase-functions/v2/scheduler");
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

      // Shown by Android even when the app is closed. The data part wakes
      // the app's monitoring service, which runs the 15-second countdown
      // and calls the patient if nobody answers; its own notification
      // then replaces this one (same channel, the app clears this tag).
      await admin.messaging().send({
        token,
        notification: {
          title: `Fall Detected: ${patientName}`,
          body: "MediWrist will call the patient in 15 seconds unless you respond.",
        },
        data: {type: "fall"},
        android: {
          priority: "high",
          notification: {
            channelId: "fall_alerts_v3",
            tag: "mediwrist_fall_push",
            sound: "fall_alarm",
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

/**
 * A reading crossing out of the safe range (heart rate outside the
 * thresholds, blood oxygen below its minimum) sends one ordinary push,
 * with the normal buzz, so the caregiver hears about it with the app
 * closed. It fires on the crossing only, not on every reading while it
 * stays out of range. The app's monitoring service shows the same alert
 * itself when it's running, and clears this push if so.
 */
exports.notifyOnAbnormalVitals = onValueWritten(
  {
    ref: "/patients/{uid}/current_vitals",
    instance: DB_INSTANCE,
  },
  async (event) => {
    const uid = event.params.uid;
    const before = event.data.before.val() || {};
    const after = event.data.after.val() || {};
    if (!after.heartRate && !after.spo2) return null;

    const db = admin.database();
    try {
      // The caregiver's own ranges for this patient win over the admin's, field by field
      // (VitalThresholds.fromMaps in lib/vitals_service.dart).
      const [globalSnap, personalSnap] = await Promise.all([
        db.ref("system_config/alert_thresholds").get(),
        db.ref(`patients/${uid}/settings/alert_thresholds`).get(),
      ]);
      const g = globalSnap.val() || {};
      const own = personalSnap.val() || {};
      const minHr = own.minHeartRate ?? g.minHeartRate ?? 50;
      const maxHr = own.maxHeartRate ?? g.maxHeartRate ?? 120;
      const minSpo2 = own.minSpo2 ?? g.minSpo2 ?? 92;
      const hrOut = (v) => typeof v === "number" && v > 0 && (v < minHr || v > maxHr);
      const spo2Out = (v) => typeof v === "number" && v > 0 && v < minSpo2;

      const alerts = [];
      if (hrOut(after.heartRate) && !hrOut(before.heartRate)) {
        alerts.push({
          kind: "hr",
          title: after.heartRate > maxHr ? "Heart Rate High" : "Heart Rate Low",
          body: `Heart rate is ${after.heartRate} bpm, outside the safe range of ${minHr}–${maxHr} bpm.`,
        });
      }
      if (spo2Out(after.spo2) && !spo2Out(before.spo2)) {
        alerts.push({
          kind: "spo2",
          title: "Blood Oxygen Low",
          body: `Blood oxygen is ${after.spo2}%, below the safe level of ${minSpo2}%.`,
        });
      }
      if (alerts.length === 0) return null;

      const [profileSnap, tokenSnap] = await Promise.all([
        db.ref(`patients/${uid}/profile`).get(),
        db.ref(`patients/${uid}/fcm_token`).get(),
      ]);
      const token = tokenSnap.val();
      if (!token) return null;
      const patientName = (profileSnap.val() || {}).name || "Patient";

      for (const a of alerts) {
        await admin.messaging().send({
          token,
          notification: {title: `${a.title}: ${patientName}`, body: a.body},
          data: {type: "vital", kind: a.kind},
          android: {
            priority: "high",
            notification: {channelId: "vital_alerts", tag: `mediwrist_${a.kind}_push`, sound: "default"},
          },
        });
      }
      logger.info(`Reading alert sent for patient ${uid}: ${alerts.map((a) => a.kind).join(", ")}`);
      return null;
    } catch (error) {
      logger.error(`Failed to send reading alert for ${uid}:`, error);
      return null;
    }
  },
);

// The audit log is kept for a rolling week (owner's rule, 2026-10-21). The admin
// console also hides anything older, so a missed run never shows stale entries.
const AUDIT_KEEP_MS = 7 * 24 * 60 * 60 * 1000;

/**
 * Deletes audit_log entries older than a week, once a day. Pages through the
 * oldest entries and removes each page in one multi-path update. An entry with
 * no numeric timestamp is left alone: it can't be shown to be old.
 */
exports.purgeOldAuditLogs = onSchedule(
  {
    schedule: "every day 03:00",
    timeZone: "Asia/Kuala_Lumpur",
    region: "asia-southeast1",
  },
  async () => {
    const ref = admin.database().ref("audit_log");
    const cutoff = Date.now() - AUDIT_KEEP_MS;
    let removed = 0;
    for (;;) {
      const page = await ref.orderByChild("timestamp").endAt(cutoff).limitToFirst(500).get();
      const updates = {};
      page.forEach((child) => {
        const stamp = child.child("timestamp").val();
        if (typeof stamp === "number" && stamp < cutoff) updates[child.key] = null;
      });
      const count = Object.keys(updates).length;
      if (count === 0) break;
      await ref.update(updates);
      removed += count;
    }
    logger.info(`Audit log: removed ${removed} entries older than 7 days`);
  },
);
