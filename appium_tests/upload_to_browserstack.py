"""Uploads the release APK to BrowserStack and saves its bs:// id in .env.

Build the APK first:  flutter build apk --release   (from the project root)
Then run:             python upload_to_browserstack.py
"""
import re
import sys
from pathlib import Path

import requests
from dotenv import dotenv_values

HERE = Path(__file__).parent
ENV = HERE / ".env"
APK = HERE.parent / "build" / "app" / "outputs" / "flutter-apk" / "app-release.apk"


def main():
    cfg = dotenv_values(ENV)
    user, key = cfg.get("BROWSERSTACK_USERNAME"), cfg.get("BROWSERSTACK_ACCESS_KEY")
    if not user or not key:
        sys.exit("Set BROWSERSTACK_USERNAME and BROWSERSTACK_ACCESS_KEY in .env first.")
    if not APK.exists():
        sys.exit(f"No APK at {APK}. Run `flutter build apk --release` in the project root.")

    print(f"Uploading {APK.name} ({APK.stat().st_size / 1e6:.0f} MB)...")
    with APK.open("rb") as f:
        r = requests.post("https://api-cloud.browserstack.com/app-automate/upload",
                          auth=(user, key), files={"file": f}, data={"custom_id": "MediWrist"}, timeout=600)
    r.raise_for_status()
    app_url = r.json()["app_url"]
    print("Uploaded:", app_url)

    text = ENV.read_text(encoding="utf-8")
    text = re.sub(r"^BROWSERSTACK_APP=.*$", f"BROWSERSTACK_APP={app_url}", text, flags=re.M) \
        if re.search(r"^BROWSERSTACK_APP=", text, flags=re.M) else text + f"\nBROWSERSTACK_APP={app_url}\n"
    ENV.write_text(text, encoding="utf-8")
    print("Saved to .env as BROWSERSTACK_APP.")


if __name__ == "__main__":
    main()
