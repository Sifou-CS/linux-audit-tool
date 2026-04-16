#!/bin/bash
# =============================================================================
# FILE        : config.sh
# PROJECT     : ShellEye - Linux Audit & Monitoring Tool
# DESCRIPTION : Central configuration file. All global variables (colors,
#               credentials, paths) are defined here. Edit this file before
#               first use to set your remote server details and email address.
# USAGE       : Sourced automatically by main.sh — do not run directly.
# =============================================================================

# ---------------------------------------------------------------------------
# ANSI COLOR CODES
# ---------------------------------------------------------------------------
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'   # No Color (reset)

# ---------------------------------------------------------------------------
# REMOTE SERVER SETTINGS
# Update these values before using the "Send Report" feature.
# ---------------------------------------------------------------------------
R_USER="your_username"          # SSH username on the remote server
R_IP="your_server_ip"           # IP address or hostname of the remote server
DEFAULT_REMOTE_PATH="your_path_to_reports"  # Destination path on the server

# ---------------------------------------------------------------------------
# EMAIL SETTINGS
# Requires msmtp to be configured (~/.msmtprc). See install.sh for details.
# ---------------------------------------------------------------------------
EMAIL_RECIPIENT="your_email"
EMAIL_SUBJECT="System Report - $(hostname) - $(date '+%Y-%m-%d')"

# ---------------------------------------------------------------------------
# LOCAL REPORT DIRECTORY
# All generated reports (txt, html) are saved under this path.
# ---------------------------------------------------------------------------
REPORT_BASE_DIR="$HOME/reports"

# ---------------------------------------------------------------------------
# ALERT THRESHOLDS (percentage %)
# If usage exceeds these values, a warning is shown (and an email is sent).
# ---------------------------------------------------------------------------
CPU_ALERT_THRESHOLD=80
RAM_ALERT_THRESHOLD=80
DISK_ALERT_THRESHOLD=80
