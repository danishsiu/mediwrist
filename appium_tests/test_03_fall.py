"""TC07-TC10: the fall alert and the caregiver's response."""
import time

from helpers import find, is_shown, sign_in_caregiver, tap, wait_for

APP = "com.example.mediwrist"


def _signed_in_and_safe(driver, caregiver, sim):
    sim.normal()
    sign_in_caregiver(driver, *caregiver)
    wait_for(driver, "All Clear")


def test_tc07_fall_opens_the_countdown(driver, caregiver, sim):
    _signed_in_and_safe(driver, caregiver, sim)
    sim.fall()
    wait_for(driver, "Fall Detected", timeout=20)
    wait_for(driver, "seconds")
    wait_for(driver, "Call now")
    driver.back()  # the countdown must not close on Back
    assert is_shown(driver, "Call now"), "the countdown should not be dismissible"
    tap(driver, "Mark as safe")
    sim.normal()


def test_tc08_mark_as_safe_resolves_the_fall(driver, caregiver, sim):
    _signed_in_and_safe(driver, caregiver, sim)
    sim.fall()
    wait_for(driver, "Call now", timeout=20)
    tap(driver, "Mark as safe")
    deadline = time.time() + 15
    while time.time() < deadline and sim.device_status() != "Safe":
        time.sleep(1)
    assert sim.device_status() == "Safe", "Mark as safe should set deviceStatus back to Safe"
    wait_for(driver, "All Clear", timeout=20)


def test_tc09_no_response_calls_the_patient(driver, caregiver, sim):
    _signed_in_and_safe(driver, caregiver, sim)
    started = int(time.time() * 1000)
    sim.fall()
    wait_for(driver, "Call now", timeout=20)
    time.sleep(35)  # the 30 s countdown plus a margin
    # The call hands over to the phone's dialer, so MediWrist leaves the foreground.
    left_app = driver.current_package != APP
    assert left_app or sim.audit_contains("Auto-call", started), "the patient should be called automatically when the countdown ends"
    driver.activate_app(APP)
    sim.normal()


def test_tc10_fall_alert_arrives_with_the_app_in_the_background(driver, caregiver, sim):
    # Sign in once so this phone registers for push, then leave the app the way
    # a caregiver does (Home). Not a force-stop: Android blocks every push to a
    # force-stopped app by design, which is not how phones are normally used.
    _signed_in_and_safe(driver, caregiver, sim)
    driver.press_keycode(3)  # Home
    time.sleep(2)
    started = int(time.time() * 1000)
    sim.fall()
    try:
        deadline = time.time() + 30
        while time.time() < deadline and not sim.audit_contains("Server-side fall notification sent", started):
            time.sleep(2)
        assert sim.audit_contains("Server-side fall notification sent", started), \
            "the Cloud Function should send the fall push"
        driver.open_notifications()
        wait_for(driver, "Fall", timeout=60)
    finally:
        driver.back()
        sim.normal()
