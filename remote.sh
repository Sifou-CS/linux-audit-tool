#!/bin/bash
# =============================================================================
# FILE        : remote.sh
# PROJECT     : ShellEye - Linux Audit & Monitoring Tool
# DESCRIPTION : Handles sending system reports to a remote server via SSH
#               (pipe over SSH) or SCP (file copy). Also manages automated
#               delivery using cron (hourly or daily schedules).
# USAGE       : Sourced by main.sh. The --auto flag triggers send_integrated_report
#               directly, designed for cron use: bash main.sh --auto
# =============================================================================


# ---------------------------------------------------------------------------
# _check_ssh_config: Validates that R_USER and R_IP are configured before
#                    attempting any remote operation.
# ---------------------------------------------------------------------------
_check_ssh_config() {
    if [ "$R_USER" = "your_username" ] || [ "$R_IP" = "your_server_ip" ]; then
        echo -e "${RED}[!] Remote server is not configured.${NC}"
        echo -e "${RED}    Please edit config.sh and set R_USER and R_IP.${NC}"
        return 1
    fi
    return 0
}


# ---------------------------------------------------------------------------
# _build_full_report: Internal helper — generates a complete report string
#                     combining hardware and software sections.
# ---------------------------------------------------------------------------
_build_full_report() {
    local hostname
    hostname=$(hostname)

    cat <<EOF
##########################################################
           SHELLEYE — FULL SYSTEM REPORT
           Host      : $hostname
           Generated : $(date)
##########################################################

[SECTION 1 — HARDWARE DETAILS]
$(get_hw_info 2>/dev/null | sed 's/\x1B\[[0-9;]*m//g')

[SECTION 2 — SOFTWARE & SECURITY DETAILS]
$(get_detailed_sw_info 2>/dev/null | sed 's/\x1B\[[0-9;]*m//g')

##########################################################
                    END OF REPORT
##########################################################
EOF
}


# ---------------------------------------------------------------------------
# send_via_scp: Builds the report into a temp file and copies it to the
#               remote server using SCP.
# ---------------------------------------------------------------------------
send_via_scp() {

    _check_ssh_config || return 1

    local hostname
    hostname=$(hostname)
    local timestamp
    timestamp=$(date +%Y-%m-%d_%H-%M)
    local remote_dir="/home/${R_USER}/backups/${hostname}"
    local file_name="${hostname}_${timestamp}.txt"
    local tmp_file="/tmp/${file_name}"

    echo -e "${YELLOW}[*] Building report and preparing SCP transfer...${NC}"

    # Write the full report to a temporary file
    _build_full_report > "$tmp_file"

    # Create the destination directory on the remote server
    echo -e "${YELLOW}[*] Creating remote directory: ${remote_dir}${NC}"
    if ! ssh "${R_USER}@${R_IP}" "mkdir -p ${remote_dir}"; then
        echo -e "${RED}[!] Could not connect to remote server. Check SSH access.${NC}"
        rm -f "$tmp_file"
        return 1
    fi

    # Copy the report file to the remote server
    echo -e "${YELLOW}[*] Transferring file via SCP...${NC}"
    if scp "$tmp_file" "${R_USER}@${R_IP}:${remote_dir}/${file_name}"; then
        echo -e "${GREEN}[✔] File transferred successfully to: ${remote_dir}/${file_name}${NC}"
    else
        echo -e "${RED}[!] Transfer failed. Verify SSH connectivity and permissions.${NC}"
    fi

    # Clean up the temporary file
    rm -f "$tmp_file"
}


# ---------------------------------------------------------------------------
# send_integrated_report: Sends the full report directly over SSH (no temp
#                         file on disk). Logs the result to ~/reports/cron.log.
#                         Called automatically when using the --auto flag.
# ---------------------------------------------------------------------------
send_integrated_report() {

    _check_ssh_config || return 1

    local hostname
    hostname=$(hostname)
    local timestamp
    timestamp=$(date +%Y-%m-%d_%H-%M)
    local remote_dir="/home/${R_USER}/backups/${hostname}"
    local file_name="${hostname}_${timestamp}.txt"
    local log_file="$REPORT_BASE_DIR/cron.log"

    # Ensure the local log directory exists
    mkdir -p "$REPORT_BASE_DIR"

    echo -e "${YELLOW}[*] Connecting to remote server to prepare directory...${NC}"

    # Create the destination directory on the server
    if ! ssh "${R_USER}@${R_IP}" "mkdir -p ${remote_dir}"; then
        echo -e "${RED}[!] SSH connection failed.${NC}"
        echo "[$(date '+%Y-%m-%d %H:%M')] FAILED — Could not connect to ${R_IP}" >> "$log_file"
        return 1
    fi

    echo -e "${YELLOW}[*] Sending report via SSH pipe...${NC}"

    # Stream the report directly into a file on the remote server (no temp file)
    if _build_full_report | ssh "${R_USER}@${R_IP}" "cat > ${remote_dir}/${file_name}"; then
        echo -e "${GREEN}[✔] Report delivered successfully to ${R_IP}:${remote_dir}/${file_name}${NC}"
        echo "[$(date '+%Y-%m-%d %H:%M')] SUCCESS — Report sent to ${R_IP}" >> "$log_file"
    else
        echo -e "${RED}[!] Failed to deliver report.${NC}"
        echo "[$(date '+%Y-%m-%d %H:%M')] FAILED  — Could not write to ${R_IP}" >> "$log_file"
        return 1
    fi
}


# ---------------------------------------------------------------------------
# remote_report_menu: Interactive menu for managing remote delivery and
#                     cron scheduling.
# ---------------------------------------------------------------------------
remote_report_menu() {

    [ -t 1 ] && clear

    # Absolute path of the main script — used for cron job entries
    local script_path
    script_path=$(readlink -f "$0")

    while true; do
        echo ""
        echo -e "${BLUE}==========================================${NC}"
        echo -e "${BLUE}         REPORT DELIVERY MANAGER          ${NC}"
        echo -e "${BLUE}==========================================${NC}"
        echo -e "  1) Send report now  (SSH pipe)"
        echo -e "  2) Send report now  (SCP file copy)"
        echo -e "  3) Schedule hourly  (every hour via cron)"
        echo -e "  4) Schedule daily   (midnight via cron)"
        echo -e "  5) Stop all automated deliveries"
        echo -e "  ${RED}6) Back to Main Menu${NC}"
        echo -e "${BLUE}------------------------------------------${NC}"

        local choice
        read -rp "  Choose an option [1-6]: " choice

        case $choice in
            1)
                send_integrated_report
                read -rp "  Press Enter to continue..."
                ;;
            2)
                send_via_scp
                read -rp "  Press Enter to continue..."
                ;;
            3)
                # Add a cron job that runs every hour, removing any existing entry first
                (crontab -l 2>/dev/null | grep -v "$script_path"; \
                 echo "0 * * * * $script_path --auto") | crontab -
                echo -e "${GREEN}[✔] Hourly delivery scheduled.${NC}"
                read -rp "  Press Enter to continue..."
                ;;
            4)
                # Add a cron job that runs at midnight every day
                (crontab -l 2>/dev/null | grep -v "$script_path"; \
                 echo "0 0 * * * $script_path --auto") | crontab -
                echo -e "${GREEN}[✔] Daily delivery scheduled (runs at midnight).${NC}"
                read -rp "  Press Enter to continue..."
                ;;
            5)
                # Remove all cron entries referencing this script
                crontab -l 2>/dev/null | grep -v "$script_path" | crontab -
                echo -e "${GREEN}[!] All automated deliveries have been disabled.${NC}"
                read -rp "  Press Enter to continue..."
                ;;
            6)
                return
                ;;
            *)
                echo -e "${RED}  [!] Invalid option. Please choose 1–6.${NC}"
                sleep 1
                ;;
        esac
    done
}
