#!/bin/bash
# ServiceNow Developer Instance Keep-Alive - Team Setup Script
# Run this once to set everything up automatically.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KEEPALIVE_SCRIPT="$SCRIPT_DIR/servicenow_keepalive.py"
LOG_FILE="/tmp/sn_keepalive.log"

echo "================================================"
echo " ServiceNow Keep-Alive Setup"
echo "================================================"
echo ""

# --- Check Python ---
if ! command -v python3 &>/dev/null; then
    echo "ERROR: python3 is not installed. Please install it and re-run."
    exit 1
fi
echo "✓ Python3 found: $(python3 --version)"

# --- Install Playwright ---
echo ""
echo "Installing Playwright..."
pip3 install playwright --index-url https://pypi.org/simple/ -q
PLAYWRIGHT_BIN="$(python3 -m site --user-base)/bin/playwright"
if [ ! -f "$PLAYWRIGHT_BIN" ]; then
    PLAYWRIGHT_BIN="playwright"
fi
python3 -m playwright install chromium
echo "✓ Playwright installed"

# --- Collect credentials ---
echo ""
echo "Enter your ServiceNow Developer Instance details:"
read -p "  Instance URL (e.g. https://devXXXXXX.service-now.com): " SN_URL
SN_URL="${SN_URL%/}/login.do"  # Normalize URL

read -p "  Username [admin]: " SN_USER
SN_USER="${SN_USER:-admin}"

read -s -p "  Password: " SN_PASS
echo ""

# --- Test login before saving anything ---
echo ""
echo "Testing login..."
LOGIN_RESULT=$(SN_URL="$SN_URL" SN_USER="$SN_USER" SN_PASS="$SN_PASS" python3 "$KEEPALIVE_SCRIPT" 2>&1)
echo "$LOGIN_RESULT"

if echo "$LOGIN_RESULT" | grep -q "Login successful"; then
    echo "✓ Login test passed"
else
    echo ""
    echo "ERROR: Login test failed. Please check your credentials and instance URL."
    exit 1
fi

# --- Save credentials to ~/.zshrc ---
SHELL_RC="$HOME/.zshrc"
if [ "$SHELL" = "/bin/bash" ]; then
    SHELL_RC="$HOME/.bashrc"
fi

# Remove old entries if re-running setup
sed -i '' '/# ServiceNow Keep-Alive/,/^$/d' "$SHELL_RC" 2>/dev/null || true

cat >> "$SHELL_RC" <<EOF

# ServiceNow Keep-Alive
export SN_URL="$SN_URL"
export SN_USER="$SN_USER"
export SN_PASS="$SN_PASS"
EOF
echo "✓ Credentials saved to $SHELL_RC"

# --- Set up cron (daily at 12PM, script decides if 3 days have passed) ---
CRON_JOB="0 12 * * * SN_URL=\"$SN_URL\" SN_USER=\"$SN_USER\" SN_PASS=\"$SN_PASS\" /usr/bin/python3 $KEEPALIVE_SCRIPT >> $LOG_FILE 2>&1"

# Remove old cron entry if re-running setup
(crontab -l 2>/dev/null | grep -v servicenow_keepalive) | crontab - 2>/dev/null || true
(crontab -l 2>/dev/null; echo "$CRON_JOB") | crontab -
echo "✓ Cron job set up (runs daily at 12PM, logs in every 3 days)"

echo ""
echo "================================================"
echo " Setup complete!"
echo "================================================"
echo ""
echo "  • Logs in every 3 days automatically"
echo "  • If Mac is offline, retries next day at 12PM"
echo "  • Logs: $LOG_FILE"
echo "  • Run manually anytime:"
echo "    python3 $KEEPALIVE_SCRIPT"
echo ""
