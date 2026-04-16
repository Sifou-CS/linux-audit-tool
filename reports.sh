#!/bin/bash
# =============================================================================
# FILE        : reports.sh
# PROJECT     : ShellEye - Linux Audit & Monitoring Tool
# DESCRIPTION : Generates system reports in TXT or HTML format for both
#               hardware and software modules. Reports are saved under
#               ~/reports/ and the path is stored in $report_path so that
#               email.sh can pick it up immediately after generation.
# USAGE       : Sourced by main.sh. Called from hardware and software menus.
# =============================================================================


# ---------------------------------------------------------------------------
# _write_report_header: Internal helper — writes a standard text file header.
# Arguments: $1 = report file path, $2 = section title ("SOFTWARE" / "HARDWARE")
# ---------------------------------------------------------------------------
_write_report_header() {
    local file="$1"
    local section="$2"

    cat > "$file" <<EOF
==================================================
            SHELLEYE — SYSTEM SCAN REPORT
==================================================
Date/Time    : $(date)
Hostname     : $(hostname)
Current User : $USER
==================================================

==============================
    ${section} INFORMATION
==============================

EOF
}


# ---------------------------------------------------------------------------
# generate_txt_soft: Saves a plain-text software report to ~/reports/txt/
# ---------------------------------------------------------------------------
generate_txt_soft() {

    local report_dir="$REPORT_BASE_DIR/txt"
    mkdir -p "$report_dir"

    local report_name="software_$(whoami)_$(date +%Y-%m-%d_%H-%M-%S).txt"
    report_path="$report_dir/$report_name"   # global — used by send_email

    _write_report_header "$report_path" "SOFTWARE"

    # Strip ANSI color codes before writing to the plain-text file
    get_detailed_sw_info | sed 's/\x1B\[[0-9;]*m//g' >> "$report_path"

    echo -e "${GREEN}[✔] Report saved to: $report_path${NC}"
}


# ---------------------------------------------------------------------------
# generate_txt_hard: Saves a plain-text hardware report to ~/reports/txt/
# ---------------------------------------------------------------------------
generate_txt_hard() {

    local report_dir="$REPORT_BASE_DIR/txt"
    mkdir -p "$report_dir"

    local report_name="hardware_$(whoami)_$(date +%Y-%m-%d_%H-%M-%S).txt"
    report_path="$report_dir/$report_name"   # global — used by send_email

    _write_report_header "$report_path" "HARDWARE"

    get_hw_info | sed 's/\x1B\[[0-9;]*m//g' >> "$report_path"

    echo -e "${GREEN}[✔] Report saved to: $report_path${NC}"
}


# ---------------------------------------------------------------------------
# _html_header: Internal helper — outputs the HTML <head> and opening <body>.
# Arguments: $1 = page title string
# ---------------------------------------------------------------------------
_html_header() {
    local title="$1"
    cat <<EOF
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <title>$title</title>
  <style>
    body   { font-family: 'Courier New', monospace; background: #1e1e2e; color: #cdd6f4; padding: 30px; }
    h1     { color: #89b4fa; border-bottom: 2px solid #45475a; padding-bottom: 8px; }
    h2     { color: #a6e3a1; margin-top: 24px; }
    .meta  { background: #313244; padding: 12px 16px; border-radius: 8px; margin-bottom: 20px; font-size: 0.9em; color: #bac2de; }
    .meta p{ margin: 4px 0; }
    pre    { background: #181825; padding: 16px; border-radius: 8px; overflow-x: auto; line-height: 1.5; white-space: pre-wrap; }
    .badge { display: inline-block; padding: 2px 8px; border-radius: 4px; font-size: 0.8em; }
  </style>
</head>
<body>
  <h1>🛡️ ShellEye — $title</h1>
  <div class="meta">
    <p><strong>Hostname</strong> : $(hostname)</p>
    <p><strong>Date</strong>     : $(date)</p>
    <p><strong>User</strong>     : $USER</p>
  </div>
EOF
}


# ---------------------------------------------------------------------------
# generate_html_soft: Saves an HTML software report to ~/reports/html/
# ---------------------------------------------------------------------------
generate_html_soft() {

    local report_dir="$REPORT_BASE_DIR/html"
    mkdir -p "$report_dir"

    local report_name="software_$(whoami)_$(date +%Y-%m-%d).html"
    report_path="$report_dir/$report_name"   # global — used by send_email

    # Collect data and strip color codes
    local sw_data
    sw_data=$(get_detailed_sw_info 2>/dev/null | sed 's/\x1B\[[0-9;]*m//g')

    {
        _html_header "Software Audit Report"
        echo "  <h2>Software Details</h2>"
        echo "  <pre>$sw_data</pre>"
        echo "</body>"
        echo "</html>"
    } > "$report_path"

    echo -e "${GREEN}[✔] HTML report saved to: $report_path${NC}"
}


# ---------------------------------------------------------------------------
# generate_html_hard: Saves an HTML hardware report to ~/reports/html/
# ---------------------------------------------------------------------------
generate_html_hard() {

    local report_dir="$REPORT_BASE_DIR/html"
    mkdir -p "$report_dir"

    local report_name="hardware_$(whoami)_$(date +%Y-%m-%d).html"
    report_path="$report_dir/$report_name"   # global — used by send_email

    local hw_data
    hw_data=$(get_detailed_hw_info 2>/dev/null | sed 's/\x1B\[[0-9;]*m//g')

    {
        _html_header "Hardware Audit Report"
        echo "  <h2>Hardware Details</h2>"
        echo "  <pre>$hw_data</pre>"
        echo "</body>"
        echo "</html>"
    } > "$report_path"

    echo -e "${GREEN}[✔] HTML report saved to: $report_path${NC}"
}


# ---------------------------------------------------------------------------
# generate_report_menu_h: Interactive sub-menu for hardware report generation.
# ---------------------------------------------------------------------------
generate_report_menu_h() {

    [ -t 1 ] && clear

    while true; do
        echo ""
        echo -e "${BLUE}------ Hardware Report Menu ------${NC}"
        echo -e "  1) Save as TXT (local)"
        echo -e "  2) Save as HTML (local)"
        echo -e "  3) Save as TXT and send via email"
        echo -e "  ${RED}4) Return${NC}"
        echo -e "${BLUE}----------------------------------${NC}"

        local choice
        read -rp "  Choose an option [1-4]: " choice

        case $choice in
            1)
                generate_txt_hard
                read -rp "  Press Enter to continue..."
                ;;
            2)
                generate_html_hard
                read -rp "  Press Enter to continue..."
                ;;
            3)
                generate_txt_hard
                send_email
                read -rp "  Press Enter to continue..."
                ;;
            4)
                return
                ;;
            *)
                echo -e "${RED}  [!] Invalid option. Please choose 1–4.${NC}"
                sleep 1
                ;;
        esac
    done
}


# ---------------------------------------------------------------------------
# generate_report_menu_s: Interactive sub-menu for software report generation.
# ---------------------------------------------------------------------------
generate_report_menu_s() {

    [ -t 1 ] && clear

    while true; do
        echo ""
        echo -e "${BLUE}------ Software Report Menu ------${NC}"
        echo -e "  1) Save as TXT (local)"
        echo -e "  2) Save as HTML (local)"
        echo -e "  3) Save as TXT and send via email"
        echo -e "  ${RED}4) Return${NC}"
        echo -e "${BLUE}----------------------------------${NC}"

        local choice
        read -rp "  Choose an option [1-4]: " choice

        case $choice in
            1)
                generate_txt_soft
                read -rp "  Press Enter to continue..."
                ;;
            2)
                generate_html_soft
                read -rp "  Press Enter to continue..."
                ;;
            3)
                generate_txt_soft
                send_email
                read -rp "  Press Enter to continue..."
                ;;
            4)
                return
                ;;
            *)
                echo -e "${RED}  [!] Invalid option. Please choose 1–4.${NC}"
                sleep 1
                ;;
        esac
    done
}
