"""Stands in for the wristband: writes readings to Firebase Realtime Database
in the same shape the hardware will, so the app can be tested end to end
before the hardware is connected.

Touches only the dedicated test accounts (patients/{test uid}) and, for the
threshold tests, system_config/alert_thresholds, which it restores afterwards.
"""
import time

import firebase_admin
from firebase_admin import auth, credentials, db


def now_ms():
    return int(time.time() * 1000)


class WristbandSimulator:
    def __init__(self, key_path, database_url, caregiver_email, caregiver_password,
                 admin_email=None, admin_password=None):
        if not firebase_admin._apps:
            firebase_admin.initialize_app(credentials.Certificate(key_path), {"databaseURL": database_url})
        self.caregiver_email = caregiver_email
        self.caregiver_password = caregiver_password
        self.admin_email = admin_email
        self.admin_password = admin_password
        self.uid = None
        self.admin_uid = None
        self._saved_thresholds = None

    # ---------- accounts ----------
    def _ensure_account(self, email, password, name):
        """Creates the test account if it doesn't exist, and marks it verified
        so the app's email-verification gate doesn't stop the tests."""
        try:
            user = auth.get_user_by_email(email)
        except auth.UserNotFoundError:
            user = auth.create_user(email=email, password=password, display_name=name)
        if not user.email_verified:
            auth.update_user(user.uid, email_verified=True)
        return user.uid

    def prepare(self):
        if not self.caregiver_email or not self.caregiver_password:
            raise RuntimeError("CAREGIVER_EMAIL and CAREGIVER_PASSWORD must be set in .env")
        self.uid = self._ensure_account(self.caregiver_email, self.caregiver_password, "Appium Test Caregiver")
        db.reference(f"patients/{self.uid}/profile").update({
            "name": "Appium Test Patient",
            "age": "78",
            "contactNumber": "+60 12-000 0000",
            "emergencyContactName": "Appium Test Contact",
            "emergencyContactNumber": "+60 13-000 0000",
            "registered": True,
        })
        self.normal()
        self.battery(84)
        self.clear_alerts()
        if self.admin_email:
            self.admin_uid = self._ensure_account(self.admin_email, self.admin_password, "Appium Test Admin")
            db.reference(f"admins/{self.admin_uid}").set(True)
            # Users & Links lists patient records, so the admin needs one to
            # appear there as "(you)" for the self-revoke test (UC 10.0).
            profile = db.reference(f"patients/{self.admin_uid}/profile")
            if not (profile.get() or {}).get("name"):
                profile.update({"name": "MediWrist Admin"})
            profile.update({"registered": True})
        self._saved_thresholds = db.reference("system_config/alert_thresholds").get()

    def cleanup(self):
        self.normal()
        self.clear_alerts()
        self.restore_thresholds()

    # ---------- the wristband ----------
    def vitals(self, heart_rate=72, spo2=98, status="Safe", motion="Normal"):
        db.reference(f"patients/{self.uid}/current_vitals").set({
            "heartRate": heart_rate,
            "spo2": spo2,
            "deviceStatus": status,
            "motionStatus": motion,
            "lastUpdated": now_ms(),
        })
        db.reference(f"patients/{self.uid}/vitals_history").push({
            "heartRate": heart_rate, "spo2": spo2, "timestamp": now_ms(),
        })

    def normal(self):
        self.vitals(72, 98, "Safe")

    def fall(self):
        # Only the deviceStatus changes, exactly as the hardware reports a fall:
        # the Cloud Function watches this one field.
        db.reference(f"patients/{self.uid}/current_vitals").update({
            "deviceStatus": "Danger", "motionStatus": "Fall detected", "lastUpdated": now_ms(),
        })

    def battery(self, percent, connected=True, signal="Excellent"):
        db.reference(f"patients/{self.uid}/device_health").set({
            "batteryPercent": percent, "connected": connected, "signalStrength": signal, "lastSync": now_ms(),
        })

    def device_status(self):
        return db.reference(f"patients/{self.uid}/current_vitals/deviceStatus").get()

    # ---------- alerts ----------
    def add_alert(self, title, message, alert_type="warning"):
        db.reference(f"patients/{self.uid}/alerts").push({
            "title": title, "message": message, "type": alert_type, "timestamp": now_ms(), "resolved": False,
        })

    def open_alerts(self):
        alerts = db.reference(f"patients/{self.uid}/alerts").get() or {}
        return [a for a in alerts.values() if not a.get("resolved")]

    def clear_alerts(self):
        db.reference(f"patients/{self.uid}/alerts").delete()

    # ---------- admin ----------
    def thresholds(self):
        return db.reference("system_config/alert_thresholds").get() or {}

    def restore_thresholds(self):
        ref = db.reference("system_config/alert_thresholds")
        if self._saved_thresholds is None:
            ref.delete()
        else:
            ref.set(self._saved_thresholds)

    def is_admin(self, uid):
        return bool(db.reference(f"admins/{uid}").get())

    def audit_contains(self, text, since_ms):
        # Push keys sort by time, so the latest entries need no index on the
        # database (ordering by "timestamp" would need a rules change).
        entries = db.reference("audit_log").order_by_key().limit_to_last(100).get() or {}
        return any(e.get("timestamp", 0) >= since_ms and text.lower() in str(e.get("message", "")).lower()
                   for e in entries.values())
