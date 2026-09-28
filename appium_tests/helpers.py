"""Finding and pressing things in the MediWrist app.

Flutter exposes its widgets to Android's accessibility tree, so UiAutomator2
finds them by the words on screen: a button's label or a text's content
arrives as the element's content-desc (or text, for input fields). Several
lines of one card can share one element, joined by newlines, so every lookup
here matches on "contains".
"""
import time

from appium.webdriver.common.appiumby import AppiumBy
from selenium.common.exceptions import TimeoutException
from selenium.webdriver.support import expected_conditions as EC
from selenium.webdriver.support.ui import WebDriverWait

DEFAULT_WAIT = 25


def _xpath_for(text):
    # XPath 1.0 has no escaping, so split on a quote style the text doesn't use.
    quoted = f'"{text}"' if '"' not in text else f"'{text}'"
    return (f"//*[contains(@content-desc, {quoted}) or contains(@text, {quoted}) "
            f"or contains(@hint, {quoted})]")


def find(driver, text, timeout=DEFAULT_WAIT):
    return WebDriverWait(driver, timeout).until(EC.presence_of_element_located((AppiumBy.XPATH, _xpath_for(text))))


def wait_for(driver, text, timeout=DEFAULT_WAIT):
    """Waits until the text is on screen; fails the test with a clear message if not."""
    try:
        return find(driver, text, timeout)
    except TimeoutException:
        raise AssertionError(f'"{text}" did not appear within {timeout}s') from None


def is_shown(driver, text, timeout=3):
    try:
        find(driver, text, timeout)
        return True
    except TimeoutException:
        return False


def wait_gone(driver, text, timeout=DEFAULT_WAIT):
    end = time.time() + timeout
    while time.time() < end:
        if not is_shown(driver, text, timeout=1):
            return
        time.sleep(0.5)
    raise AssertionError(f'"{text}" was still on screen after {timeout}s')


def tap(driver, text, timeout=DEFAULT_WAIT):
    el = WebDriverWait(driver, timeout).until(EC.element_to_be_clickable((AppiumBy.ACCESSIBILITY_ID, text))) \
        if _has_exact(driver, text) else wait_for(driver, text, timeout)
    el.click()
    return el


def _has_exact(driver, text):
    return bool(driver.find_elements(AppiumBy.ACCESSIBILITY_ID, text))


def fields(driver, timeout=DEFAULT_WAIT):
    return WebDriverWait(driver, timeout).until(
        EC.presence_of_all_elements_located((AppiumBy.CLASS_NAME, "android.widget.EditText")))


def type_into(element, value):
    element.click()
    element.clear()
    element.send_keys(value)


def sign_in(driver, email, password):
    wait_for(driver, "Sign in to check on the person you care for", timeout=40)
    email_field, password_field = fields(driver)[:2]
    type_into(email_field, email)
    type_into(password_field, password)
    driver.hide_keyboard() if driver.is_keyboard_shown() else None
    tap(driver, "Sign in")


def sign_in_caregiver(driver, email, password):
    sign_in(driver, email, password)
    wait_for(driver, "Live Vitals", timeout=45)


def open_tab(driver, name):
    """The five caregiver tabs (Vitals, Trends, Alerts, Device, Profile) and
    the admin pages (Overview, Device, Users, System) are labelled buttons."""
    tap(driver, name)
