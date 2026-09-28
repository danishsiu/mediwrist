"""TC11: acknowledging alerts."""
import time

from helpers import open_tab, sign_in_caregiver, tap, wait_for


def test_tc11_acknowledge_all(driver, caregiver, sim):
    sim.normal()
    sim.clear_alerts()
    sim.add_alert("Heart Rate Alert", "Heart rate of 131 bpm is outside the configured safe range (50–120 bpm).")
    sim.add_alert("SpO2 Alert", "SpO2 reading of 89% is below the configured safe minimum (92%).")
    sign_in_caregiver(driver, *caregiver)
    open_tab(driver, "Alerts")
    wait_for(driver, "Acknowledge all")
    tap(driver, "Acknowledge all")
    deadline = time.time() + 15
    while time.time() < deadline and sim.open_alerts():
        time.sleep(1)
    assert not sim.open_alerts(), "every open alert should be acknowledged in one step"
    wait_for(driver, "Acknowledged")
