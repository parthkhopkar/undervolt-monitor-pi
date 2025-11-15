# Raspberry Pi Undervoltage Monitor

This package monitors Raspberry Pi undervoltage conditions using `vcgencmd get_throttled`, analyzes the bitmask, and sends email alerts.  
The package includes:

- undervolt_monitor.sh (main monitoring script)
- config.env (email + cooldown settings)
- install.sh (installer that creates directories, installs systemd service and timer)

Place all three files in the same directory on a Pi, and run the installer.

---

## Installation

1. Upload the following three files to the Pi in the same folder:

    - undervolt_monitor.sh
    - config.env
    - install.sh

2. Run the installer:

    chmod +x install.sh
    sudo ./install.sh

The installer will:

- Create `/opt/undervolt-monitor/`
- Copy `undervolt_monitor.sh` and `config.env` into it
- Create log directory `/var/log/undervolt-monitor/`
- Create systemd service at `/etc/systemd/system/undervolt-monitor.service`
- Create systemd timer at `/etc/systemd/system/undervolt-monitor.timer`
- Enable + start the timer (runs every 30 seconds)

---

## Configuration

Edit the config file:

    sudo nano /opt/undervolt-monitor/config.env

Options:

    # Email to receive undervoltage alerts
    ALERT_EMAIL="your_email@example.com"

    # Minimum seconds between emails (default: 7200 = 2 hours)
    COOLDOWN_SECONDS=7200

---

## Checking Status

### Timer status (should be "active" and running every 30s)

    systemctl status undervolt-monitor.timer

List all timers:

    systemctl list-timers --all | grep undervolt

### Service status (shows last execution)

    systemctl status undervolt-monitor.service

### View recent service logs

    journalctl -u undervolt-monitor.service -n 50 --no-pager

---

## Log Files

Logs are stored in:

    /var/log/undervolt-monitor/debug.log
    /var/log/undervolt-monitor/alert.log

View logs:

    sudo tail -n 50 /var/log/undervolt-monitor/debug.log
    sudo tail -n 50 /var/log/undervolt-monitor/alert.log

`debug.log` runs every 30s and records:
- throttled status
- parsed hex value
- decisions
- cooldown info

`alert.log` only records when an alert email is sent.

---

## Testing

### 1. Run the monitor manually

    sudo /opt/undervolt-monitor/undervolt_monitor.sh

### 2. Check for undervoltage conditions

    vcgencmd get_throttled

Any of these mean undervoltage:

- 0x1      (past undervoltage)
- 0x10000  (current undervoltage)
- 0x50005  (combined events)
- anything non-zero containing those bits

### 3. Send a test email manually

    echo "test" | mail -s "test email" your_email@example.com

---

## Uninstallation

Disable + remove systemd units:

    sudo systemctl stop undervolt-monitor.timer
    sudo systemctl disable undervolt-monitor.timer
    sudo rm /etc/systemd/system/undervolt-monitor.timer

    sudo systemctl stop undervolt-monitor.service
    sudo systemctl disable undervolt-monitor.service
    sudo rm /etc/systemd/system/undervolt-monitor.service

    sudo systemctl daemon-reload

Remove program files:

    sudo rm -r /opt/undervolt-monitor

Remove logs (optional):

    sudo rm -r /var/log/undervolt-monitor

---

## Files Included in This Package

- `undervolt_monitor.sh`  
    Main script. Reads throttled status, checks bitmask, handles cooldown, logs results, and sends emails.

- `config.env`  
    Contains `ALERT_EMAIL` and `COOLDOWN_SECONDS`.

- `install.sh`  
    Automated installer that sets up systemd service + timer and copies files into `/opt/undervolt-monitor/`.

---

## Notes

- The timer runs every 30 seconds by default.
- You may adjust the interval inside the timer file after installation:
      /etc/systemd/system/undervolt-monitor.timer
- Requires `msmtp` + `mailutils` to be installed and configured for email sending.
- Works on any Raspberry Pi model that supports `vcgencmd`.

