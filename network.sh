#!/bin/bash
# =============================================================================
# FILE        : network.sh
# PROJECT     : ShellEye - Linux Audit & Monitoring Tool
# DESCRIPTION : Checks and displays network connectivity status, internal and
#               external IP addresses, DNS resolution, and internet access.
# USAGE       : Sourced by main.sh. Call get_netw_info from the main menu.
# =============================================================================


# ---------------------------------------------------------------------------
# get_netw_info: Displays a full network connectivity and address report.
# ---------------------------------------------------------------------------
get_netw_info() {

    [ -t 1 ] && clear

    echo -e "${BLUE}==========================================${NC}"
    echo -e "${BLUE}       NETWORK CONNECTIVITY REPORT        ${NC}"
    echo -e "${BLUE}==========================================${NC}"
    echo ""

    # --- IP Addresses ---
    local local_ip public_ip

    local_ip=$(hostname -I | awk '{print $1}')

    # Show a progress indicator while fetching the external IP (may take a few seconds)
    echo -ne "${YELLOW}  Checking external connection...${NC}\r"
    public_ip=$(curl -s --max-time 5 ifconfig.me 2>/dev/null)

    echo -e "${YELLOW}[IP ADDRESSES]${NC}"
    printf "  %-18s : %s\n" "Internal IP" "${local_ip:-N/A}"

    if [ -z "$public_ip" ]; then
        printf "  %-18s : ${RED}Unavailable (no internet?)${NC}\n" "External IP"
    else
        printf "  %-18s : ${GREEN}%s${NC}\n" "External IP" "$public_ip"
    fi
    echo ""

    # --- Connection Tests ---
    echo -e "${YELLOW}[CONNECTION TESTS]${NC}"

    # Test raw internet connectivity (ping to Google DNS)
    if ping -c 1 -W 3 8.8.8.8 &>/dev/null; then
        printf "  %-18s : ${GREEN}Online${NC}\n" "Internet (ping)"
    else
        printf "  %-18s : ${RED}Offline${NC}\n" "Internet (ping)"
    fi

    # Test DNS resolution (can the system resolve domain names?)
    if ping -c 1 -W 3 google.com &>/dev/null; then
        printf "  %-18s : ${GREEN}Working${NC}\n" "DNS Resolution"
    else
        printf "  %-18s : ${RED}Failed${NC}\n" "DNS Resolution"
    fi

    echo ""

    # --- Active Network Interfaces ---
    echo -e "${YELLOW}[ACTIVE INTERFACES]${NC}"
    # Show interface, IP, and state for each interface that has an IP assigned
    ip -o -4 addr show | awk '{printf "  %-18s : %s\n", $2, $4}'
    echo ""

    # --- Default Gateway ---
    local gateway
    gateway=$(ip route | awk '/^default/ {print $3; exit}')

    echo -e "${YELLOW}[ROUTING]${NC}"
    printf "  %-18s : %s\n" "Default Gateway" "${gateway:-N/A}"
    echo ""

    echo -e "${BLUE}==========================================${NC}"
}
