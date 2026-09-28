"""TC01-TC03: signing in and creating an account."""
from helpers import fields, sign_in, tap, type_into, wait_for, is_shown


def test_tc00_smoke_app_launches(driver):
    """Smoke test: the app opens on the sign-in screen with every entry point."""
    wait_for(driver, "Sign in to check on the person you care for", timeout=40)
    for label in ["Sign in", "Forgot password?", "Sign in with Google", "New here? Create an account"]:
        wait_for(driver, label, timeout=5)
    assert len(fields(driver)) >= 2, "email and password fields should be shown"


def test_tc01_sign_in_with_registered_account(driver, caregiver):
    email, password = caregiver
    sign_in(driver, email, password)
    wait_for(driver, "Live Vitals", timeout=45)
    for tab in ["Vitals", "Trends", "Alerts", "Device", "Profile"]:
        wait_for(driver, tab, timeout=5)


def test_tc02_wrong_password_is_refused(driver):
    sign_in(driver, "appium.nobody@example.com", "WrongPass123")
    wait_for(driver, "email and password don", timeout=30)  # "That email and password don't match..."
    assert is_shown(driver, "Sign in to check on the person you care for"), "should stay on sign-in"


def test_tc03_weak_password_is_rejected_on_sign_up(driver):
    wait_for(driver, "Sign in to check on the person you care for", timeout=40)
    tap(driver, "New here? Create an account")
    wait_for(driver, "Create a caregiver account to get started")
    email_field, password_field = fields(driver)[:2]
    type_into(email_field, "appium.weak@example.com")
    type_into(password_field, "abc123")  # 6 characters: Firebase would accept it, our rule must not
    if driver.is_keyboard_shown():
        driver.hide_keyboard()
    tap(driver, "Create account")
    wait_for(driver, "at least 8 characters", timeout=15)
    assert is_shown(driver, "Create a caregiver account to get started"), "no account should be created"
