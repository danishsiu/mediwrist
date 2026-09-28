"""TC12-TC14: the admin console (thresholds and admin access)."""
import time

from appium.webdriver.common.appiumby import AppiumBy

from helpers import fields, open_tab, sign_in, tap, type_into, wait_for


def _admin_console(driver, admin):
    sign_in(driver, *admin)
    wait_for(driver, "Overview", timeout=45)


def _threshold_fields(driver):
    open_tab(driver, "System")
    wait_for(driver, "Alert thresholds")
    boxes = fields(driver)
    assert len(boxes) >= 3, "min heart rate, max heart rate and min SpO2 fields should be shown"
    return boxes[:3]


def _save(driver):
    if driver.is_keyboard_shown():
        driver.hide_keyboard()
    tap(driver, "Save thresholds")


def test_tc12_impossible_thresholds_are_rejected(driver, admin, sim):
    before = sim.thresholds()
    _admin_console(driver, admin)
    min_hr, max_hr, min_spo2 = _threshold_fields(driver)
    type_into(min_hr, "130")
    type_into(max_hr, "120")
    type_into(min_spo2, "92")
    _save(driver)
    wait_for(driver, "Min heart rate must be lower than max heart rate", timeout=10)
    time.sleep(1)
    assert sim.thresholds() == before, "nothing should be saved (UC 6.0)"


def test_tc13_valid_thresholds_are_saved_and_logged(driver, admin, sim):
    started = int(time.time() * 1000)
    _admin_console(driver, admin)
    min_hr, max_hr, min_spo2 = _threshold_fields(driver)
    type_into(min_hr, "55")
    type_into(max_hr, "110")
    type_into(min_spo2, "93")
    _save(driver)
    try:
        deadline = time.time() + 15
        while time.time() < deadline and sim.thresholds().get("maxHeartRate") != 110:
            time.sleep(1)
        saved = sim.thresholds()
        assert (saved.get("minHeartRate"), saved.get("maxHeartRate"), saved.get("minSpo2")) == (55, 110, 93)
        assert sim.audit_contains("thresholds updated", started), "the change should be in the audit log"
    finally:
        sim.restore_thresholds()  # these thresholds apply to every patient


def test_tc14_admin_cannot_revoke_own_access(driver, admin, sim):
    _admin_console(driver, admin)
    open_tab(driver, "Users")
    driver.find_element(AppiumBy.ANDROID_UIAUTOMATOR,
                        'new UiScrollable(new UiSelector().scrollable(true))'
                        '.scrollIntoView(new UiSelector().descriptionContains("(you)"))')
    own_revoke = driver.find_element(
        AppiumBy.XPATH, '//*[contains(@content-desc,"(you)")]/following::*[@content-desc="Revoke admin"][1]')
    own_revoke.click()
    wait_for(driver, "revoke your own admin access", timeout=10)
    assert sim.is_admin(sim.admin_uid), "the admin should still be an admin (UC 10.0)"
