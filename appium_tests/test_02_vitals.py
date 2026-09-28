"""TC04-TC06: live vitals follow what the wristband writes."""
import time

from helpers import sign_in_caregiver, wait_for


def test_tc04_normal_readings_show_all_clear(driver, caregiver, sim):
    sim.vitals(heart_rate=75, spo2=98)
    sign_in_caregiver(driver, *caregiver)
    wait_for(driver, "All Clear")
    wait_for(driver, "75")
    wait_for(driver, "98")


def test_tc05_high_heart_rate_raises_an_alert(driver, caregiver, sim):
    sim.clear_alerts()
    sim.normal()
    sign_in_caregiver(driver, *caregiver)
    wait_for(driver, "All Clear")
    sim.vitals(heart_rate=130, spo2=97)
    wait_for(driver, "Heart Rate High")
    wait_for(driver, "Above range")
    time.sleep(2)
    assert sim.open_alerts(), "an alert should be written for a heart rate above the safe range"
    sim.normal()


def test_tc06_low_blood_oxygen_raises_an_alert(driver, caregiver, sim):
    sim.clear_alerts()
    sim.normal()
    sign_in_caregiver(driver, *caregiver)
    wait_for(driver, "All Clear")
    sim.vitals(heart_rate=76, spo2=90)
    wait_for(driver, "Blood Oxygen Low")
    wait_for(driver, "Below range")
    time.sleep(2)
    assert sim.open_alerts(), "an alert should be written for blood oxygen below the minimum"
    sim.normal()
