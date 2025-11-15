#!/bin/bash
set -e

# Simple installer for the undervolt-monitor package.
# Expects:
#   - undervolt_monitor.sh
#   - config.env
# to live in the same directory as this install.sh.

DEST_DIR="/opt/undervolt-monitor"
LOG_DIR="/var/log/undervolt-monitor"
SERVICE_FILE="/etc/systemd/system/undervolt-monitor.service"
TIMER_FILE="/etc/systemd/system/undervolt-monitor.timer"

# ---- Helpers ----
require_root() {
    if [ "$EUID" -ne 0 ]; then
        echo "Please run this script as root, e.g.:"
        echo "  sudo $0"
        exit 1
    fi
}

detect_source_dir() {
    # Directory where install.sh lives
    SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    echo "$SRC_DIR"
}

# ---- Main install ----
require_root
SRC_DIR="$(detect_source_dir)"

echo "Source directory: $SRC_DIR"
echo "Installing undervolt-monitor to $DEST_DIR ..."
echo

# Ensure required files exist
if [ ! -f "$SRC_DIR/undervolt_monitor.sh" ]; then
    echo "ERROR: $SRC_DIR/undervolt_monitor.sh not found."
    exit 1
fi

if [ ! -f "$SRC_DIR/config.env" ]; then
    echo "ERROR: $SRC_DIR/config.env not found."
    exit 1
fi

# Create destination and log directories
mkdir -p "$DEST_DIR"
mkdir -p "$LOG_DIR"

# Copy files
cp "$SRC_DIR/undervolt_monitor.sh" "$DEST_DIR/"
cp "$SRC_DIR/config.env" "$DEST_DIR/"
chmod +x "$DEST_DIR/undervolt_monitor.sh"

echo "Copied undervolt_monitor.sh and config.env to $DEST_DIR"
echo

# Create systemd service
cat > "$SERVICE_FILE" <<EOF
[Unit]
Description=Raspberry Pi Undervoltage Monitor

[Service]
Type=oneshot
ExecStart=$DEST_DIR/undervolt_monitor.sh
EOF

echo "Created service: $SERVICE_FILE"

# Create systemd timer
cat > "$TIMER_FILE" <<EOF
[Unit]
Description=Run Undervoltage Monitor Every 30 Seconds

[Timer]
OnBootSec=30
OnUnitActiveSec=30
Unit=undervolt-monitor.service

[Install]
WantedBy=timers.target
EOF

echo "Created timer: $TIMER_FILE"
echo

# Reload systemd and enable timer
systemctl daemon-reload
systemctl enable --now undervolt-monitor.timer

echo "Systemd reloaded."
echo "Timer enabled and started: undervolt-monitor.timer"
echo

echo "You can check status with:"
echo "  systemctl status undervolt-monitor.timer"
echo "  systemctl status undervolt-monitor.service"
echo
echo "Logs are in:"
echo "  $LOG_DIR/debug.log"
echo "  $LOG_DIR/alert.log"
echo
echo "Done."

