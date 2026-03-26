#!/usr/bin/env python3
"""
ServiceNow Developer Instance Keep-Alive Script
Logs into your ServiceNow dev instance every 3 days to prevent hibernation.
Runs daily via cron but only logs in if 3+ days have passed since last success.
This handles missed runs (Mac offline/asleep) by retrying the next day.
"""

import os
import sys
import json
from datetime import datetime, date
from playwright.sync_api import sync_playwright, TimeoutError as PlaywrightTimeout

# --- Config ---
SN_URL       = os.getenv("SN_URL", "https://dev339934.service-now.com/login.do")
SN_USER      = os.getenv("SN_USER", "")
SN_PASS      = os.getenv("SN_PASS", "")
INTERVAL_DAYS = 3
STATE_FILE   = os.path.expanduser("~/.sn_keepalive_state.json")


def load_last_run():
    if os.path.exists(STATE_FILE):
        with open(STATE_FILE) as f:
            data = json.load(f)
            return date.fromisoformat(data.get("last_success", "2000-01-01"))
    return date(2000, 1, 1)


def save_last_run():
    with open(STATE_FILE, "w") as f:
        json.dump({"last_success": date.today().isoformat()}, f)


def login():
    if not SN_USER or not SN_PASS:
        print("ERROR: Set SN_USER and SN_PASS environment variables.")
        sys.exit(1)

    last_run = load_last_run()
    days_since = (date.today() - last_run).days

    if days_since < INTERVAL_DAYS:
        print(f"Last login was {days_since} day(s) ago. Next login due in {INTERVAL_DAYS - days_since} day(s). Skipping.")
        return

    print(f"Last login was {days_since} day(s) ago. Logging in now...")

    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        page = browser.new_page()

        print(f"Opening {SN_URL} ...")
        page.goto(SN_URL, wait_until="networkidle")

        page.fill("#user_name", SN_USER)
        page.fill("#user_password", SN_PASS)
        page.click("#sysverb_login")

        try:
            page.wait_for_url("**/navpage.do**", timeout=15000)
            success = True
        except PlaywrightTimeout:
            success = "login" not in page.url

        if success:
            print(f"[{datetime.now()}] Login successful! Instance is now active.")
            save_last_run()
        else:
            print(f"[{datetime.now()}] Login may have failed. Check credentials.")
            print("Screenshot saved to /tmp/sn_login_debug.png")
            page.screenshot(path="/tmp/sn_login_debug.png")

        browser.close()


if __name__ == "__main__":
    login()
