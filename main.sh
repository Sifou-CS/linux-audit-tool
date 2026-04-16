#!/bin/bash
# =============================================================================
# FILE        : main.sh
# PROJECT     : ShellEye - Linux Audit & Monitoring Tool
# DESCRIPTION : Entry point for ShellEye. Loads all modules and presents the
#               interactive main menu. Supports a non-interactive --auto mode
#               designed for cron-based automated report delivery.
#
# USAGE       : bash main.sh            — launch interactive menu
#               bash main.sh --auto     — send report automatically (for cron)
#               bash main.sh --help     — display help information
#
# REQUIREMENTS: bash, msmtp, openssh-client, curl
#               Run install.sh once to install all dependencies.
#
# STRUCTURE   :
#   main.sh       — entry point (this file)
#   config.sh     — global settings (edit before first use)
#   hardware.sh   — CPU, RAM, Disk, GPU info
#   software.sh   — OS, packages, services, ports
#   network.sh    — IP addresses, connectivity tests
#   reports.sh    — TXT and HTML report generation
#   remote.sh     — SSH/SCP delivery and cron scheduling
#   email.sh      — email delivery via msmtp
#   install.sh    — dependency installer
# =============================================================================

# Load all modules (each file must exist alongside main.sh)
SCRIPT_DIR=$(dirname "$(readlink -f "$0")")

source "$SCRIPT_DIR/config.sh"
source "$SCRIPT_DIR/hardware.sh"
source "$SCRIPT_DIR/software.sh"
source "$SCRIPT_DIR/network.sh"
source "$SCRIPT_DIR/reports.sh"
source "$SCRIPT_DIR/remote.sh"
source "$SCRIPT_DIR/email.sh"


# ---------------------------------------------------------------------------
# show_logo: Prints the ShellEye ASCII banner.
# ---------------------------------------------------------------------------
show_logo() {
    echo -e "${BLUE}"
    echo "  ██████  ██   ██ ███████ ██      ██      ███████ ██    ██ ███████ "
    echo " ██       ██   ██ ██      ██      ██      ██       ██  ██  ██      "
    echo "  █████   ███████ █████   ██      ██      █████     ████   █████   "
    echo "      ██  ██   ██ ██      ██      ██      ██         ██    ██      "
    echo "  ██████  ██   ██ ███████ ███████ ███████ ███████    ██    ███████ "
    echo -e "${NC}"
    echo -e "${YELLOW}        >>--- Linux Audit & Monitoring Tool v1.1 ---<<${NC}"
    echo -e "${BLUE}         Host: $(hostname)   |   User: $(whoami)   |   $(date '+%Y-%m-%d %H:%M')${NC}"
    echo ""
}


# ---------------------------------------------------------------------------
# show_help: Displays usage instructions and exits.
# ---------------------------------------------------------------------------
show_help() {
    echo ""
    echo -e "${BOLD}ShellEye — Linux Audit & Monitoring Tool${NC}"
    echo ""
    echo -e "${YELLOW}USAGE:${NC}"
    echo "  bash main.sh              Launch the interactive menu"
    echo "  bash main.sh --auto       Send a system report to the remote server"
    echo "                            (non-interactive; intended for cron jobs)"
    echo "  bash main.sh --help       Show this help message"
    echo ""
    echo -e "${YELLOW}SETUP:${NC}"
    echo "  1. Run:   sudo bash install.sh     to install dependencies"
    echo "  2. Edit:  config.sh                to set your server IP, username,"
    echo "                                     and email address"
    echo "  3. Run:   bash main.sh             to start the tool"
    echo ""
    echo -e "${YELLOW}MODULES:${NC}"
    printf "  %-22s %s\n" "Software Information"  "OS, services, packages, ports, logins"
    printf "  %-22s %s\n" "Hardware Information"  "CPU, RAM, Disk, GPU, thermals"
    printf "  %-22s %s\n" "Network Status"        "IP addresses, connectivity tests"
    printf "  %-22s %s\n" "Report Delivery"       "SSH, SCP, email, cron scheduling"
    echo ""
    echo -e "${YELLOW}CRON EXAMPLE (run daily at midnight):${NC}"
    echo "  0 0 * * * /path/to/main.sh --auto"
    echo ""
    echo -e "${YELLOW}LOGS:${NC}"
    echo "  Cron delivery logs are saved to: ~/reports/cron.log"
    echo "  Email errors are logged to:      ~/.msmtp.log"
    echo ""
}


# ---------------------------------------------------------------------------
# check_dependencies: Warns if any required tool is missing.
# ---------------------------------------------------------------------------
check_dependencies() {
    local missing=0
    local deps=("msmtp" "ssh" "scp" "curl" "ss" "ip")

    for dep in "${deps[@]}"; do
        if ! command -v "$dep" &>/dev/null; then
            echo -e "${YELLOW}[!] Optional dependency not found: $dep${NC}"
            missing=1
        fi
    done

    if [ "$missing" -eq 1 ]; then
        echo -e "${YELLOW}    Run 'sudo bash install.sh' to install missing tools.${NC}"
        echo ""
    fi
}


# ---------------------------------------------------------------------------
# menu_software: Sub-menu for software information and reports.
# ---------------------------------------------------------------------------
menu_software() {

    while true; do
        [ -t 1 ] && clear
        echo -e "${YELLOW}===== Software Information =====${NC}"
        echo -e "  1) Basic Information"
        echo -e "  2) Detailed Information"
        echo -e "  3) Generate Report"
        echo -e "  ${RED}4) Back${NC}"
        echo -e "${YELLOW}================================${NC}"

        local choice
        read -rp "  Choose an option [1-4]: " choice

        case $choice in
            1)
                get_sw_info
                read -rp "  Press Enter to continue..."
                ;;
            2)
                get_detailed_sw_info
                read -rp "  Press Enter to continue..."
                ;;
            3)
                generate_report_menu_s
                ;;
            4)
                return
                ;;
            *)
                echo -e "${RED}  [!] Invalid option. Try again.${NC}"
                sleep 1
                ;;
        esac
    done
}


# ---------------------------------------------------------------------------
# menu_hardware: Sub-menu for hardware information and reports.
# ---------------------------------------------------------------------------
menu_hardware() {

    while true; do
        [ -t 1 ] && clear
        echo -e "${YELLOW}===== Hardware Information =====${NC}"
        echo -e "  1) Basic Information"
        echo -e "  2) Detailed Information"
        echo -e "  3) Generate Report"
        echo -e "  ${RED}4) Back${NC}"
        echo -e "${YELLOW}================================${NC}"

        local choice
        read -rp "  Choose an option [1-4]: " choice

        case $choice in
            1)
                get_hw_info
                read -rp "  Press Enter to continue..."
                ;;
            2)
                get_detailed_hw_info
                read -rp "  Press Enter to continue..."
                ;;
            3)
                generate_report_menu_h
                ;;
            4)
                return
                ;;
            *)
                echo -e "${RED}  [!] Invalid option. Try again.${NC}"
                sleep 1
                ;;
        esac
    done
}


# ===========================================================================
# ENTRY POINT — Handle command-line flags before entering the interactive loop
# ===========================================================================

case "$1" in
    --auto)
        # Non-interactive mode: send report and exit (used by cron)
        send_integrated_report
        exit $?
        ;;
    --help | -h)
        show_help
        exit 0
        ;;
    "")
        # No argument: fall through to interactive menu
        ;;
    *)
        echo -e "${RED}[!] Unknown option: $1${NC}"
        echo "    Use --help for usage information."
        exit 1
        ;;
esac


# ---------------------------------------------------------------------------
# Interactive main menu loop
# ---------------------------------------------------------------------------
check_dependencies   # Warn about missing tools on startup

while true; do

    [ -t 1 ] && clear
    show_logo

    echo -e "${YELLOW}===== MAIN MENU =====${NC}"
    echo -e "  1) Software Information"
    echo -e "  2) Hardware Information"
    echo -e "  3) Network Status"
    echo -e "  4) Send / Schedule Report"
    echo -e "  5) Help"
    echo -e "  ${RED}6) Exit${NC}"
    echo -e "${YELLOW}=====================${NC}"
    echo ""

    read -rp "  Choose an option [1-6]: " choice

    case $choice in
        1)
            menu_software
            ;;
        2)
            menu_hardware
            ;;
        3)
            get_netw_info
            read -rp "  Press Enter to continue..."
            ;;
        4)
            remote_report_menu
            ;;
        5)
            [ -t 1 ] && clear
            show_help
            read -rp "  Press Enter to return to menu..."
            ;;
        6)
            echo -e "${GREEN}  Goodbye!${NC}"
            echo ""
            exit 0
            ;;
        *)
            echo -e "${RED}  [!] Invalid option. Please choose 1–6.${NC}"
            sleep 1
            ;;
    esac

done
