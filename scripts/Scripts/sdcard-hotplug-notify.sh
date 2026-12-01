#!/usr/bin/env bash
# Triggered by udev when an SD card / USB storage is inserted.
# Sends a desktop notification and optionally runs the health check.

DEVICE="$1"
LOGFILE="/tmp/sdcard-hotplug-$(date +%Y%m%d-%H%M%S).log"

# Wait for device to settle
sleep 2

# Get device info
MODEL=$(lsblk -dno MODEL "$DEVICE" 2>/dev/null | xargs)
SIZE=$(lsblk -dno SIZE "$DEVICE" 2>/dev/null | xargs)

# Find the user's display for notifications
DISPLAY_USER=$(who | awk '{print $1}' | head -1)
DISPLAY_UID=$(id -u "$DISPLAY_USER" 2>/dev/null || echo 1000)

# Send desktop notification
sudo -u "$DISPLAY_USER" \
    DISPLAY=:0 \
    DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${DISPLAY_UID}/bus" \
    notify-send -u normal -t 15000 \
    "🔍 SD Card Detected" \
    "Device: $DEVICE\nModel: ${MODEL:-Unknown}\nSize: ${SIZE:-Unknown}\n\nRun health check:\nsudo sdcard-health-check $DEVICE" \
    2>/dev/null || true

echo "[$(date)] SD card detected: $DEVICE ($MODEL, $SIZE)" >> "$LOGFILE"
