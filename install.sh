#!/bin/bash
# =============================================================================
# FILE        : install.sh
# PROJECT     : ShellEye - Linux Audit & Monitoring Tool
# DESCRIPTION : Installs all required system dependencies for ShellEye.
#               Run this script once before using the tool for the first time.
# USAGE       : sudo bash install.sh
# DEPENDENCIES: apt (Debian/Ubuntu-based systems)
# =============================================================================

# Colors (defined locally since config.sh may not be sourced yet)
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# ---------------------------------------------------------------------------
# check_root: Ensures the script is run with root/sudo privileges.
# ---------------------------------------------------------------------------
check_root() {
    if [ "$EUID" -ne 0 ]; then
        echo -e "${RED}[!] This script must be run as root. Use: sudo bash install.sh${NC}"
        exit 1
    fi
}

# ---------------------------------------------------------------------------
# check_apt: Ensures the system uses apt (Debian/Ubuntu only).
# ---------------------------------------------------------------------------
check_apt() {
    if ! command -v apt &>/dev/null; then
        echo -e "${RED}[!] 'apt' not found. This installer supports Debian/Ubuntu only.${NC}"
        exit 1
    fi
}

# ---------------------------------------------------------------------------
# install_deps: Installs each required package, skipping already-installed ones.
# ---------------------------------------------------------------------------
install_deps() {
    local packages=("bash" "msmtp" "msmtp-mta" "openssh-client" "curl" "lm-sensors")

    echo -e "${BLUE}==========================================${NC}"
    echo -e "${BLUE}     ShellEye — Dependency Installer      ${NC}"
    echo -e "${BLUE}==========================================${NC}"
    echo ""

    echo -e "${YELLOW}[*] Updating package lists...${NC}"
    apt update -qq

    echo ""
    echo -e "${YELLOW}[*] Installing dependencies...${NC}"
    echo ""

    for pkg in "${packages[@]}"; do
        # Check if the package is already installed
        if dpkg -l "$pkg" &>/dev/null; then
            echo -e "  ${GREEN}[✔]${NC} $pkg — already installed"
        else
            echo -e "  ${YELLOW}[+]${NC} Installing $pkg..."
            if apt install -y "$pkg" -qq; then
                echo -e "  ${GREEN}[✔]${NC} $pkg — installed successfully"
            else
                echo -e "  ${RED}[✘]${NC} $pkg — installation failed"
            fi
        fi
    done

    echo ""
    echo -e "${GREEN}[✔] All done! Run the tool with: bash main.sh${NC}"
    echo ""
    echo -e "${YELLOW}[!] Reminder: Configure your email settings in ~/.msmtprc${NC}"
    echo -e "${YELLOW}    and update config.sh with your server IP and credentials.${NC}"
}

# --- Entry Point ---
check_root
check_apt
install_deps
