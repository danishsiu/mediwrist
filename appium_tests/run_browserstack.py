"""Runs the whole suite on every phone in the device matrix (Table 4.12),
one after another (they share one test account, so never in parallel), and
writes one JUnit report per device to reports/.

    python run_browserstack.py              # every device
    python run_browserstack.py -k tc07      # extra arguments go to pytest

Check the device names against BrowserStack's list for your plan:
https://www.browserstack.com/list-of-browsers-and-platforms/app_automate
"""
import os
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).parent

DEVICES = [
    ("Google Pixel 8", "14.0"),
    ("Samsung Galaxy S23", "13.0"),
    ("Xiaomi Redmi Note 11", "11.0"),  # Xiaomi: the strictest background limits
    ("Vivo Y21", "11.0"),              # budget phone, older Android
]


def main():
    (HERE / "reports").mkdir(exist_ok=True)
    summary = []
    for name, version in DEVICES:
        slug = name.lower().replace(" ", "-")
        print(f"\n=== {name} (Android {version}) ===")
        env = dict(os.environ, TARGET="browserstack", BS_DEVICE=name, BS_OS_VERSION=version)
        code = subprocess.call(
            [sys.executable, "-m", "pytest", f"--junitxml=reports/results-{slug}.xml", *sys.argv[1:]],
            cwd=HERE, env=env)
        summary.append((name, version, "passed" if code == 0 else "had failures"))
    print("\nSummary")
    for name, version, result in summary:
        print(f"  {name} (Android {version}): {result}")
    print("Videos and logs: https://app-automate.browserstack.com/dashboard")


if __name__ == "__main__":
    main()
