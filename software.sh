#!/bin/bash
# =============================================================================
# FILE        : software.sh
# PROJECT     : ShellEye - Linux Audit & Monitoring Tool
# DESCRIPTION : Collects and displays software/OS information including running
#               services, installed packages, top CPU consumers, recent logins,
#               and open network ports. Provides basic and detailed modes.
# USAGE       : Sourced by main.sh. Functions called from the software menu.
# =============================================================================


# ---------------------------------------------------------------------------
# get_sw_info: Displays a concise software and system status summary.
# ---------------------------------------------------------------------------
get_sw_info() {

    [ -t 1 ] && clear

    echo -e "${BLUE}==========================================${NC}"
    echo -e "${BLUE}       SOFTWARE & SYSTEM REPORT (Basic)   ${NC}"
    echo -e "${BLUE}==========================================${NC}"
    echo ""

    # Collect basic system identity
    local os_name kernel arch up_time current_user
    os_name=$(grep '^PRETTY_NAME=' /etc/os-release | cut -d= -f2 | tr -d '"')
    kernel=$(uname -r)
    arch=$(uname -m)
    up_time=$(uptime -p)
    current_user=$(whoami)

    echo -e "${YELLOW}[CORE IDENTITY]${NC}"
    printf "  %-18s : %s\n" "OS"           "$os_name"
    printf "  %-18s : %s\n" "Kernel"       "$kernel"
    printf "  %-18s : %s\n" "Architecture" "$arch"
    echo ""

    # Collect system status counters
    local failed_count logged_users pkg_count

    failed_count=$(systemctl list-units --state=failed --no-legend 2>/dev/null | wc -l)
    logged_users=$(who | wc -l)
    pkg_count=$(dpkg -l 2>/dev/null | wc -l)

    echo -e "${YELLOW}[SYSTEM STATUS]${NC}"
    printf "  %-18s : %s\n" "Uptime"        "$up_time"
    printf "  %-18s : ${GREEN}%s${NC}\n" "Current User" "$current_user"
    printf "  %-18s : %s\n" "Logged-in Users" "$logged_users"
    printf "  %-18s : %s\n" "Installed Packages" "$pkg_count"

    if [ "$failed_count" -gt 0 ]; then
        printf "  %-18s : ${RED}%s (Action Required!)${NC}\n" "Failed Services" "$failed_count"
    else
        printf "  %-18s : ${GREEN}0 (All Stable)${NC}\n" "Failed Services"
    fi
    echo ""

    # Top 5 CPU-consuming processes
    echo -e "${YELLOW}[TOP 5 CPU CONSUMERS]${NC}"
    printf "  ${BLUE}%-12s %-7s %-5s %-5s %-15s${NC}\n" "USER" "PID" "%CPU" "%MEM" "COMMAND"
    ps aux --sort=-%cpu | head -n 6 | tail -n 5 | \
        awk '{printf "  %-12s %-7s %-5s %-5s %-15s\n", $1, $2, $3, $4, $11}'
    echo ""

    # Last 5 login sessions
    echo -e "${YELLOW}[LAST 5 LOGINS]${NC}"
    last -n 5 | head -n 5 | awk '{printf "  %s\n", $0}'
    echo ""

    # Open listening ports
    echo -e "${YELLOW}[OPEN PORTS]${NC}"
    ss -tuln 2>/dev/null | awk 'NR>1 {printf "  %-8s %s\n", $1, $5}'
    echo ""

    echo -e "${BLUE}==========================================${NC}"
}


# ---------------------------------------------------------------------------
# get_detailed_sw_info: Full software report with security information,
#                       pending updates, and service health overview.
# ---------------------------------------------------------------------------
get_detailed_sw_info() {

    [ -t 1 ] && clear

    echo -e "${BLUE}==========================================${NC}"
    echo -e "${BLUE}    DETAILED SOFTWARE & SECURITY REPORT   ${NC}"
    echo -e "${BLUE}==========================================${NC}"
    echo ""

    # --- Core Identity ---
    local os_name kernel arch up_time current_user

    os_name=$(grep '^PRETTY_NAME=' /etc/os-release | cut -d= -f2 | tr -d '"')
    kernel=$(uname -r)
    arch=$(uname -m)
    up_time=$(uptime -p)
    current_user=$(whoami)

    echo -e "${YELLOW}[CORE IDENTITY]${NC}"
    printf "  %-20s : %s\n" "OS"           "$os_name"
    printf "  %-20s : %s\n" "Kernel"       "$kernel"
    printf "  %-20s : %s\n" "Architecture" "$arch"
    echo ""

    # --- Packages & Updates ---
    local pkg_count updates

    pkg_count=$(dpkg -l 2>/dev/null | wc -l)
    updates=$(apt list --upgradable 2>/dev/null | grep -c upgradable)

    echo -e "${YELLOW}[PACKAGES & UPDATES]${NC}"
    printf "  %-20s : %s\n" "Installed Packages" "$pkg_count"

    if [ "$updates" -gt 0 ]; then
        printf "  %-20s : ${RED}%s update(s) available${NC}\n" "Pending Updates" "$updates"
    else
        printf "  %-20s : ${GREEN}System is up-to-date${NC}\n" "Pending Updates"
    fi
    echo ""

    # --- Service Health ---
    local active_srv total_srv failed_count logged_users

    active_srv=$(systemctl list-units --type=service --state=running --no-legend 2>/dev/null | wc -l)
    total_srv=$(systemctl list-units --type=service --all --no-legend 2>/dev/null | wc -l)
    failed_count=$(systemctl list-units --state=failed --no-legend 2>/dev/null | wc -l)
    logged_users=$(who | wc -l)

    echo -e "${YELLOW}[SYSTEM SERVICES]${NC}"
    printf "  %-20s : %s\n" "Uptime"         "$up_time"
    printf "  %-20s : ${GREEN}%s${NC}\n" "Current User"  "$current_user"
    printf "  %-20s : %s\n" "Logged-in Users" "$logged_users"
    printf "  %-20s : %s running / %s total\n" "Services" "$active_srv" "$total_srv"

    if [ "$failed_count" -gt 0 ]; then
        printf "  %-20s : ${RED}%s (Action Required!)${NC}\n" "Failed Services" "$failed_count"
    else
        printf "  %-20s : ${GREEN}0 (Stable)${NC}\n" "Failed Services"
    fi
    echo ""

    # --- Top 10 CPU Consumers ---
    echo -e "${YELLOW}[TOP 10 CPU CONSUMERS]${NC}"
    printf "  ${BLUE}%-12s %-7s %-5s %-5s %-15s${NC}\n" "USER" "PID" "%CPU" "%MEM" "COMMAND"
    ps aux --sort=-%cpu | head -n 11 | tail -n 10 | \
        awk '{printf "  %-12s %-7s %-5s %-5s %-15s\n", $1, $2, $3, $4, $11}'
    echo ""

    # --- Recent Login History ---
    echo -e "${YELLOW}[RECENT LOGINS (Last 5)]${NC}"
    last -n 5 | head -n 5 | awk '{printf "  %s\n", $0}'
    echo ""

    # --- Open Ports ---
    echo -e "${YELLOW}[OPEN PORTS]${NC}"
    ss -tuln 2>/dev/null | awk 'NR>1 {printf "  %-8s %s\n", $1, $5}'
    echo ""

    echo -e "${BLUE}==========================================${NC}"
}
