#!/bin/bash

# -------- Config & basics --------
CONFIG_FILE="/opt/undervolt-monitor/config.env"
[ -f "$CONFIG_FILE" ] && source "$CONFIG_FILE"

# Defaults if not set in config
ALERT_EMAIL="${ALERT_EMAIL:-}"
COOLDOWN_SECONDS="${COOLDOWN_SECONDS:-7200}"

VCGENCMD=/usr/bin/vcgencmd
MAIL=/usr/bin/mail

LOG_DIR="/var/log/undervolt-monitor"
ALERT_LOG="$LOG_DIR/alert.log"
DEBUG_LOG="$LOG_DIR/debug.log"

mkdir -p "$LOG_DIR"

NOW_HUMAN="$(date '+%Y-%m-%d %H:%M:%S')"
NOW_EPOCH="$(date +%s)"

# If email is not configured, just log and exit
if [ -z "$ALERT_EMAIL" ]; then
    echo "$NOW_HUMAN ERROR: ALERT_EMAIL not set in $CONFIG_FILE" >> "$DEBUG_LOG"
    exit 0
fi

# -------- Get throttled status --------
STATUS="$($VCGENCMD get_throttled 2>&1)"
echo "$NOW_HUMAN STATUS: $STATUS" >> "$DEBUG_LOG"

# Extract the hex value after '0x'
HEX=$(echo "$STATUS" | sed -n 's/.*0x\([0-9A-Fa-f]\+\).*/0x\1/p')

if [ -z "$HEX" ]; then
    echo "$NOW_HUMAN ERROR: could not parse hex from STATUS" >> "$DEBUG_LOG"
    exit 0
fi

# Convert hex to integer and test bits
VAL=$((HEX))

UNDER_V_PAST=$(( VAL & 0x1 ))       # bit 0: under-voltage has occurred
UNDER_V_NOW=$(( VAL & 0x10000 ))    # bit 16: under-voltage is currently happening

if (( UNDER_V_PAST != 0 || UNDER_V_NOW != 0 )); then
    # -------- Undervoltage detected --------
    LAST_ALERT=$(tail -n 1 "$ALERT_LOG" 2>/dev/null | awk '{print $1}')

    if [ -z "$LAST_ALERT" ]; then
        DIFF=9999999
    else
        DIFF=$((NOW_EPOCH - LAST_ALERT))
    fi

    if [ "$DIFF" -gt "$COOLDOWN_SECONDS" ]; then
        echo "$NOW_EPOCH UNDERVOLT DETECTED: VAL=$VAL HEX=$HEX PAST=$UNDER_V_PAST NOW=$UNDER_V_NOW" >> "$ALERT_LOG"

        MESSAGE=$(cat <<EOF
Your Raspberry Pi detected *undervoltage*.

Status line: $STATUS
Hex value  : $HEX (dec $VAL)
Past undervolt bit: $UNDER_V_PAST
Current undervolt bit: $UNDER_V_NOW

Time: $NOW_HUMAN
Host: $(hostname)
EOF
)
        echo "$MESSAGE" | $MAIL -s "⚠️ Raspberry Pi Undervoltage Alert" "$ALERT_EMAIL"

        echo "$NOW_HUMAN ALERT SENT (diff=${DIFF}s)" >> "$DEBUG_LOG"
    else
        echo "$NOW_HUMAN UNDERVOLT present but alert suppressed (last ${DIFF}s ago)" >> "$DEBUG_LOG"
    fi
else
    echo "$NOW_HUMAN No undervoltage bits set (VAL=$VAL HEX=$HEX)" >> "$DEBUG_LOG"
fi
