#!/bin/bash
# =============================================================================
# FILE        : email.sh
# PROJECT     : ShellEye - Linux Audit & Monitoring Tool
# DESCRIPTION : Sends the most recently generated report file via email using
#               msmtp. The recipient and subject are read from config.sh.
#               Requires msmtp to be installed and configured (~/.msmtprc).
# USAGE       : Sourced by main.sh. Call send_email after generating a report.
# =============================================================================


# ---------------------------------------------------------------------------
# send_email: Sends the current $report_path file to $EMAIL_RECIPIENT.
#             The global variable $report_path must be set before calling this.
# ---------------------------------------------------------------------------
send_email() {
    local recipient="$EMAIL_RECIPIENT"
    local subject="$EMAIL_SUBJECT"
    local report_file="$report_path"

    echo ""
    echo -e "${YELLOW}[*] Preparing to send report via email...${NC}"

    # Verify that msmtp is available on this system
    if ! command -v msmtp &>/dev/null; then
        echo -e "${RED}[!] msmtp is not installed. Run: sudo bash install.sh${NC}"
        return 1
    fi

    # Verify that a report file actually exists
    if [ ! -f "$report_file" ]; then
        echo -e "${RED}[!] No report found at: $report_file${NC}"
        echo -e "${RED}    Please generate a report first before sending.${NC}"
        return 1
    fi

    echo -e "    Recipient : ${CYAN}$recipient${NC}"
    echo -e "    Subject   : ${CYAN}$subject${NC}"
    echo -e "    File      : ${CYAN}$report_file${NC}"
    echo ""

    # Compose and send the email using msmtp
    {
        echo "To: $recipient"
        echo "Subject: $subject"
        echo ""
        cat "$report_file"
    } | msmtp "$recipient"

    # Check msmtp exit code to confirm success or failure
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}[✔] Email sent successfully to: $recipient${NC}"
    else
        echo -e "${RED}[!] Failed to send email. Check your msmtp configuration at ~/.msmtprc${NC}"
        echo -e "${RED}    For logs, see: ~/.msmtp.log${NC}"
        return 1
    fi
}