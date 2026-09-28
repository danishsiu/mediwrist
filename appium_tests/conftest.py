"""Shared set-up for the MediWrist Appium suite.

One setting, TARGET in .env, decides where the tests run:
  TARGET=local         -> the Appium server on this PC and an emulator or phone
  TARGET=browserstack  -> real devices on BrowserStack App Automate

Every test gets a fresh app, so tests never depend on each other's state.
"""
import json
import os
from pathlib import Path

import pytest
from appium import webdriver
from appium.options.android import UiAutomator2Options
from dotenv import load_dotenv

HERE = Path(__file__).parent
load_dotenv(HERE / ".env")

APP_PACKAGE = "com.example.mediwrist"
TARGET = os.getenv("TARGET", "local").lower()
REPORTS = HERE / "reports"


def env(name, default=None):
    value = os.getenv(name, default)
    return value.strip() if isinstance(value, str) else value


def _capabilities(test_name):
    caps = {
        "platformName": "Android",
        "appium:automationName": "UiAutomator2",
        "appium:autoGrantPermissions": True,  # notifications and phone calls, or the prompts block the tests
        "appium:newCommandTimeout": 300,
    }
    if TARGET == "browserstack":
        caps["appium:app"] = env("BROWSERSTACK_APP")  # bs://... from upload_to_browserstack.py
        caps["bstack:options"] = {
            "userName": env("BROWSERSTACK_USERNAME"),
            "accessKey": env("BROWSERSTACK_ACCESS_KEY"),
            "deviceName": env("BS_DEVICE", "Google Pixel 8"),
            "platformVersion": env("BS_OS_VERSION", "14.0"),
            "projectName": "MediWrist",
            "buildName": env("BS_BUILD", "MediWrist FYP test cycle"),
            "sessionName": test_name,
            "appiumVersion": "2.19.0",
            "deviceLogs": True,
            "networkLogs": False,
        }
    else:
        caps["appium:appPackage"] = APP_PACKAGE
        caps["appium:appActivity"] = ".MainActivity"
        caps["appium:noReset"] = False  # clears app data, so every test starts signed out
        if env("LOCAL_UDID"):
            caps["appium:udid"] = env("LOCAL_UDID")
        apk = env("LOCAL_APK")
        if apk:
            caps["appium:app"] = str((HERE / apk).resolve()) if not Path(apk).is_absolute() else apk
    return caps


def _server_url():
    if TARGET == "browserstack":
        return "https://hub-cloud.browserstack.com/wd/hub"
    return env("APPIUM_URL", "http://127.0.0.1:4723")


@pytest.hookimpl(tryfirst=True, hookwrapper=True)
def pytest_runtest_makereport(item, call):
    # Lets the driver fixture see whether the test passed, to screenshot
    # failures and to mark the BrowserStack session passed or failed.
    outcome = yield
    report = outcome.get_result()
    setattr(item, "rep_" + report.when, report)


@pytest.fixture
def driver(request):
    if TARGET == "browserstack" and not (env("BROWSERSTACK_USERNAME") and env("BROWSERSTACK_APP")):
        pytest.skip("BROWSERSTACK_USERNAME, BROWSERSTACK_ACCESS_KEY and BROWSERSTACK_APP must be set in .env")
    name = request.node.name
    options = UiAutomator2Options().load_capabilities(_capabilities(name))
    drv = webdriver.Remote(_server_url(), options=options)
    drv.implicitly_wait(0)
    # XPath 2 in some UiAutomator2 server versions (BrowserStack's among them)
    # can't evaluate axes like following::, which TC14 uses; XPath 1 can.
    drv.update_settings({"enforceXPath1": True})
    yield drv

    rep = getattr(request.node, "rep_call", None)
    failed = rep is None or rep.failed
    if failed:
        REPORTS.mkdir(exist_ok=True)
        try:
            drv.get_screenshot_as_file(str(REPORTS / f"{name}.png"))
        except Exception:
            pass
    if TARGET == "browserstack":
        status = "failed" if failed else "passed"
        reason = (str(rep.longrepr).splitlines()[-1] if failed and rep is not None else "All steps passed")[:250]
        drv.execute_script("browserstack_executor: " + json.dumps(
            {"action": "setSessionStatus", "arguments": {"status": status, "reason": reason}}))
    drv.quit()


@pytest.fixture(scope="session")
def sim():
    """The wristband simulator (writes readings to Firebase). Skips the test
    when no service account is configured, rather than failing it."""
    from firebase_sim import WristbandSimulator
    key = env("FIREBASE_SERVICE_ACCOUNT")
    if not key or not (HERE / key).exists() and not Path(key).exists():
        pytest.skip("FIREBASE_SERVICE_ACCOUNT is not set: add the service account key to run this test")
    s = WristbandSimulator(
        key_path=str(HERE / key) if (HERE / key).exists() else key,
        database_url=env("FIREBASE_DATABASE_URL",
                         "https://mediwrist-f35e9-default-rtdb.asia-southeast1.firebasedatabase.app"),
        caregiver_email=env("CAREGIVER_EMAIL"),
        caregiver_password=env("CAREGIVER_PASSWORD"),
        admin_email=env("ADMIN_EMAIL"),
        admin_password=env("ADMIN_PASSWORD"),
    )
    s.prepare()
    yield s
    s.cleanup()


@pytest.fixture
def caregiver(sim):
    return env("CAREGIVER_EMAIL"), env("CAREGIVER_PASSWORD")


@pytest.fixture
def admin(sim):
    if not env("ADMIN_EMAIL"):
        pytest.skip("ADMIN_EMAIL is not set")
    return env("ADMIN_EMAIL"), env("ADMIN_PASSWORD")
