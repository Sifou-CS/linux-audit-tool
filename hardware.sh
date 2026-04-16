#!/bin/bash
# =============================================================================
# FILE        : hardware.sh
# PROJECT     : ShellEye - Linux Audit & Monitoring Tool
# DESCRIPTION : Collects and displays hardware information (CPU, RAM, Disk,
#               GPU, Network interfaces). Provides a basic and a detailed mode.
#               Sends an email alert if CPU usage exceeds the defined threshold.
# USAGE       : Sourced by main.sh. Functions called from the hardware menu.
# =============================================================================


# ---------------------------------------------------------------------------
# get_hw_info: Displays a basic hardware summary (no root required).
# ---------------------------------------------------------------------------
get_hw_info() {

    # Only clear the screen when running interactively (not when redirected to file)
    [ -t 1 ] && clear

    echo -e "${BLUE}==========================================${NC}"
    echo -e "${BLUE}     HARDWARE RESOURCES REPORT (Basic)    ${NC}"
    echo -e "${BLUE}==========================================${NC}"
    echo ""

    # --- CPU ---
    local cpu_model
    local cpu_cores
    local load_avg
    local cpu_usage

    cpu_model=$(lscpu | grep "Model name" | cut -d':' -f2 | sed 's/^[[:space:]]*//')
    cpu_cores=$(lscpu | grep "^CPU(s)" | awk '{print $2}')
    load_avg=$(uptime | awk -F'load average:' '{print $2}')
    # Get integer CPU usage: 100 minus idle percentage
    cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print 100 - $8}' | cut -d'.' -f1)

    echo -e "${YELLOW}[CPU]${NC}"
    printf "  %-18s : %s\n" "Model"        "$cpu_model"
    printf "  %-18s : %s\n" "Cores"        "$cpu_cores"
    printf "  %-18s : %s\n" "Load Average" "$load_avg"
    printf "  %-18s : %s%%\n" "Current Usage" "$cpu_usage"

    # Alert if CPU usage is above threshold
    if [ "$cpu_usage" -gt "$CPU_ALERT_THRESHOLD" 2>/dev/null ]; then
        echo -e "  ${RED}[!] ALERT: CPU usage is critically high (${cpu_usage}%)${NC}"
        echo "ALERT: CPU usage reached ${cpu_usage}% on $(hostname) at $(date)" | msmtp "$EMAIL_RECIPIENT" 2>/dev/null
    fi
    echo ""

    # --- RAM ---
    local ram_total ram_used ram_free ram_usage_percent

    read -r ram_total ram_used ram_free <<< "$(free -m | awk 'NR==2 {print $2, $3, $4}')"
    ram_usage_percent=$(( ram_used * 100 / ram_total ))

    echo -e "${YELLOW}[MEMORY (RAM)]${NC}"
    printf "  %-18s : %s MB\n"       "Total"     "$ram_total"
    printf "  %-18s : %s MB (%s%%)\n" "Used"      "$ram_used" "$ram_usage_percent"
    printf "  %-18s : %s MB\n"       "Free"       "$ram_free"

    if [ "$ram_usage_percent" -gt "$RAM_ALERT_THRESHOLD" ]; then
        echo -e "  ${RED}[!] Warning: High RAM usage detected!${NC}"
    fi
    echo ""

    # --- Disk ---
    local d_total d_used d_perc d_perc_num

    read -r d_total d_used d_perc <<< "$(df -h / | awk 'NR==2 {print $2, $3, $5}')"
    d_perc_num=$(echo "$d_perc" | sed 's/%//')

    echo -e "${YELLOW}[DISK — Root (/)]${NC}"
    printf "  %-18s : %s\n"      "Total Size"  "$d_total"
    printf "  %-18s : %s (%s)\n" "Used Space"  "$d_used" "$d_perc"

    if [ "$d_perc_num" -gt "$DISK_ALERT_THRESHOLD" ]; then
        echo -e "  ${RED}[!] Warning: Disk is almost full!${NC}"
    fi
    echo ""

    # --- GPU ---
    local gpu
    gpu=$(lspci 2>/dev/null | grep -i vga | cut -d':' -f3)

    echo -e "${YELLOW}[GPU]${NC}"
    printf "  %-18s : %s\n" "Detected" "${gpu:-N/A}"
    echo ""

    # --- Network Interfaces ---
    echo -e "${YELLOW}[NETWORK INTERFACES]${NC}"
    # Show interface name and MAC address
    ip -o link show | awk '{printf "  %-18s : %s\n", $2, $17}'
    echo ""

    echo -e "${BLUE}==========================================${NC}"
}


# ---------------------------------------------------------------------------
# get_detailed_hw_info: Full hardware report including thermals, BIOS,
#                       USB devices, and virtualization detection.
#                       Requires root for some dmidecode fields.
# ---------------------------------------------------------------------------
get_detailed_hw_info() {

    # Request sudo early so subsequent sudo calls in this function don't prompt mid-output
    if [ "$EUID" -ne 0 ]; then
        echo -e "${YELLOW}[!] Some details require elevated privileges. Please authenticate:${NC}"
        sudo -v || {
            echo -e "${RED}[!] Authentication failed. Returning to menu...${NC}"
            sleep 2
            return 1
        }
    fi

    [ -t 1 ] && clear

    echo -e "${BLUE}==========================================${NC}"
    echo -e "${BLUE}   HARDWARE RESOURCES REPORT (Detailed)   ${NC}"
    echo -e "${BLUE}==========================================${NC}"
    echo ""

    # --- CPU ---
    local cpu_model cpu_cores load_avg cpu_usage

    cpu_model=$(lscpu | grep "Model name" | cut -d':' -f2 | sed 's/^[[:space:]]*//')
    cpu_cores=$(lscpu | grep "^CPU(s)" | awk '{print $2}')
    load_avg=$(uptime | awk -F'load average:' '{print $2}')
    cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print 100 - $8}' | cut -d'.' -f1)

    echo -e "${YELLOW}[CPU]${NC}"
    printf "  %-22s : %s\n"    "Model"         "$cpu_model"
    printf "  %-22s : %s\n"    "Cores"          "$cpu_cores"
    printf "  %-22s : %s\n"    "Load Average"   "$load_avg"
    printf "  %-22s : %s%%\n"  "Current Usage"  "$cpu_usage"

    if [ "$cpu_usage" -gt "$CPU_ALERT_THRESHOLD" 2>/dev/null ]; then
        echo -e "  ${RED}[!] ALERT: CPU usage is critically high (${cpu_usage}%)${NC}"
        echo "ALERT: CPU usage reached ${cpu_usage}% on $(hostname) at $(date)" | msmtp "$EMAIL_RECIPIENT" 2>/dev/null
    fi
    echo ""

    # --- RAM ---
    local ram_total ram_used ram_free ram_usage_percent

    read -r ram_total ram_used ram_free <<< "$(free -m | awk 'NR==2 {print $2, $3, $4}')"
    ram_usage_percent=$(( ram_used * 100 / ram_total ))

    echo -e "${YELLOW}[MEMORY (RAM)]${NC}"
    printf "  %-22s : %s MB\n"       "Total"  "$ram_total"
    printf "  %-22s : %s MB (%s%%)\n" "Used"  "$ram_used" "$ram_usage_percent"
    printf "  %-22s : %s MB\n"       "Free"   "$ram_free"

    if [ "$ram_usage_percent" -gt "$RAM_ALERT_THRESHOLD" ]; then
        echo -e "  ${RED}[!] Warning: High RAM usage detected!${NC}"
    fi
    echo ""

    # --- Disk ---
    local d_total d_used d_perc d_perc_num

    read -r d_total d_used d_perc <<< "$(df -h / | awk 'NR==2 {print $2, $3, $5}')"
    d_perc_num=$(echo "$d_perc" | sed 's/%//')

    echo -e "${YELLOW}[DISK — Root (/)]${NC}"
    printf "  %-22s : %s\n"      "Total Size"  "$d_total"
    printf "  %-22s : %s (%s)\n" "Used Space"  "$d_used" "$d_perc"

    if [ "$d_perc_num" -gt "$DISK_ALERT_THRESHOLD" ]; then
        echo -e "  ${RED}[!] Warning: Disk is almost full!${NC}"
    fi
    echo ""

    # --- CPU Thermal & Frequency ---
    local temp cpu_freq status

    temp=$(sensors 2>/dev/null | grep "Package id 0" | awk '{print $4}')
    cpu_freq=$(awk '/MHz/{print $4; exit}' /proc/cpuinfo | cut -d'.' -f1)

    # Determine power mode based on current CPU frequency
    if [ -n "$cpu_freq" ] && [ "$cpu_freq" -gt 2800 ]; then
        status="${RED}High Performance${NC}"
    elif [ -n "$cpu_freq" ] && [ "$cpu_freq" -lt 1200 ]; then
        status="${BLUE}Power Saving${NC}"
    else
        status="${GREEN}Normal${NC}"
    fi

    echo -e "${YELLOW}[CPU THERMAL & FREQUENCY]${NC}"
    printf "  %-22s : %s\n"   "Temperature"    "${temp:-N/A (sensors not available)}"
    printf "  %-22s : %s MHz\n" "Current Freq"  "${cpu_freq:-N/A}"
    printf "  %-22s : "        "Power Mode"
    echo -e "${status:-N/A}"
    echo ""

    # --- Motherboard & BIOS (requires root) ---
    local board_sn bios_ver

    board_sn=$(sudo dmidecode -s baseboard-serial-number 2>/dev/null)
    bios_ver=$(sudo dmidecode -s bios-version 2>/dev/null)

    echo -e "${YELLOW}[MOTHERBOARD & BIOS]${NC}"
    printf "  %-22s : %s\n" "Board Serial"  "${board_sn:-Permission Denied}"
    printf "  %-22s : %s\n" "BIOS Version"  "${bios_ver:-N/A}"
    echo ""

    # --- GPU ---
    local gpu
    gpu=$(lspci 2>/dev/null | grep -i vga | cut -d':' -f3)

    echo -e "${YELLOW}[GPU]${NC}"
    printf "  %-22s : %s\n" "Detected" "${gpu:-N/A}"
    echo ""

    # --- Network Interfaces ---
    echo -e "${YELLOW}[NETWORK INTERFACES & MAC]${NC}"
    ip -o link show | awk '{printf "  %-18s MAC: %s\n", $2, $17}'
    echo ""

    # --- USB Devices ---
    echo -e "${YELLOW}[USB DEVICES]${NC}"
    lsusb 2>/dev/null | awk -F': ' '{print "  - " $2}'
    echo ""

    # --- Virtualization Detection ---
    local virt_type
    virt_type=$(systemd-detect-virt 2>/dev/null)

    echo -e "${YELLOW}[ENVIRONMENT]${NC}"
    if [ "$virt_type" != "none" ] && [ -n "$virt_type" ]; then
        echo -e "  ${YELLOW}[!] Virtual environment detected: $virt_type${NC}"
        echo -e "  ${BLUE}    Note: Some physical sensors may be hidden by the hypervisor.${NC}"
    else
        echo -e "  ${GREEN}[+] Running on physical hardware.${NC}"
    fi
    echo ""

    echo -e "${BLUE}==========================================${NC}"
}
