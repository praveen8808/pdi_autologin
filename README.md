# ServiceNow Developer Instance Keep-Alive

Automatically logs into your ServiceNow Developer instance every 3 days to prevent it from hibernating.

> **Why?** ServiceNow Developer instances hibernate after 14 days of inactivity and eventually get deleted. This tool keeps yours alive in the background without you having to remember.

---

## Prerequisites

- macOS
- Python 3 installed (`python3 --version` to check)
- Your own [ServiceNow Developer Instance](https://developer.servicenow.com) — sign up for free if you don't have one

---

## Setup (one time)

**1. Clone the repo**
```bash
git clone <https://github.com/praveen8808/pdi_autologin.git>
cd <repo-folder>
```

**2. Run the setup script**
```bash
bash setup_sn_keepalive.sh
```

The script will ask you for:
- Your instance URL (e.g. `https://devXXXXXX.service-now.com`)
- Your username (usually `admin`)
- Your password

It will then test your login, save your credentials, and schedule the cron job automatically.

---

## What happens after setup

| What | Details |
|---|---|
| Runs | Daily at 12PM |
| Logs in | Only if 3+ days have passed since last login |
| Missed run (Mac offline) | Retries automatically the next day at 12PM |
| Logs | `/tmp/sn_keepalive.log` |

---

## Run manually

If you want to trigger a login immediately (e.g. after a long break):

```bash
python3 servicenow_keepalive.py
```

---

## Check logs

```bash
cat /tmp/sn_keepalive.log
```

---

## Re-run setup (e.g. password changed)

Just run the setup script again — it will overwrite the old credentials and cron job:

```bash
bash setup_sn_keepalive.sh
```

---

## Files

| File | Purpose |
|---|---|
| `servicenow_keepalive.py` | Main script — handles login and 3-day interval tracking |
| `setup_sn_keepalive.sh` | One-time setup — installs dependencies, collects credentials, schedules cron |
| `README.md` | This file |

---

## Troubleshooting

**Login failed during setup**
- Double-check your instance URL includes `https://` and is in the format `https://devXXXXXX.service-now.com`
- Verify credentials by logging in manually at your instance URL

**Cron not running**
- Make sure your Mac is on and awake at 12PM — the script will catch up the next day if missed
- Check logs: `cat /tmp/sn_keepalive.log`

**Playwright install failed**
- Ensure you have internet access and pip is working: `pip3 --version`
- Try manually: `pip3 install playwright --index-url https://pypi.org/simple/`
