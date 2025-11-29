#!/bin/bash

mkdir -p "$LOG_DIR"

log_event() {
    local level="$1"
    local message="$2"
    local timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    echo "[$timestamp] [$level] $message" >> "$LOG_FILE"
}

# ==========================================
# FEATURE 6: REAL-TIME NETWORK CHECK
# ==========================================
wait_for_internet() {
    # If ping fails, we enter a holding pattern
    if ! ping -c 1 8.8.8.8 &> /dev/null; then
        log_event "WARN" "Internet lost. Pausing..."
        
        # Stop any existing spinner to prevent UI glitches
        if [ -n "$SPIN_PID" ]; then kill "$SPIN_PID" 2>/dev/null; fi
        
        tput civis
        while ! ping -c 1 8.8.8.8 &> /dev/null; do
            # Simple manual animation to save resources
            echo -ne "\r${CLR_RED}⚠ Waiting for internet connection...${CLR_RESET}"
            sleep 2
        done
        
        # Clean line and resume
        echo -ne "\r\033[K"
        log_event "INFO" "Internet restored. Resuming."
        
        # Restart spinner if it was supposed to be running
        if [ "$(type -t start_spinner)" == "function" ]; then
            start_spinner "Resuming..."
        fi
    fi
}

# Wrapper that checks internet before every command
run_with_retry() {
    local cmd="$1"
    local retries=$MAX_RETRIES
    local count=0
    
    until [ $count -ge $retries ]; do
        wait_for_internet # <--- Check before trying
        
        timeout "$TIMEOUT_SEC" bash -c "$cmd" && return 0
        
        count=$((count + 1))
        sleep 1
    done
    return 1
}

# ==========================================
# FEATURE 8: TELEGRAM NOTIFICATIONS
# ==========================================
send_telegram_summary() {
    local total=$1
    local updated=$2
    local failed=$3
    
    # Only send if configured
    if [ -z "$TELEGRAM_BOT_TOKEN" ] || [ -z "$TELEGRAM_CHAT_ID" ]; then
        return
    fi
    
    # Only send if there were actual updates or failures (don't spam if all skipped)
    if [ $updated -eq 0 ] && [ $failed -eq 0 ]; then
        return
    fi

    local msg="<b>Git Updater Report</b>%0A"
    msg+="━━━━━━━━━━━━━━━━%0A"
    msg+="✅ Updated: $updated%0A"
    msg+="❌ Failed: $failed%0A"
    msg+="📂 Total Scanned: $total%0A"
    
    if [ $failed -gt 0 ]; then
        msg+="⚠️ <i>Check logs for failure details.</i>"
    else
        msg+="🎉 <i>All systems nominal.</i>"
    fi

    curl -s -X POST "https://api.telegram.org/bot$TELEGRAM_BOT_TOKEN/sendMessage" \
        -d chat_id="$TELEGRAM_CHAT_ID" \
        -d text="$msg" \
        -d parse_mode="HTML" > /dev/null
        
    log_event "INFO" "Telegram notification sent."
}

# ==========================================
# FEATURE 7: JSON REPORTING
# ==========================================
# Initialize report file
echo "[]" > "$REPORT_FILE"

append_to_report() {
    local name="$1"
    local status="$2" # updated, failed, skipped
    local path="$3"
    
    if [ "$GENERATE_JSON_REPORT" != "true" ]; then return; fi

    # Temporary file magic to append to JSON array
    # Requires 'jq' usually, but here is a bash-only workaround
    # We just keep it simple: Line based JSON objects for now to avoid dependency hell
    
    echo "{\"name\": \"$name\", \"status\": \"$status\", \"path\": \"$path\", \"time\": \"$(date)\"}" >> "$REPORT_FILE.jsonl"
}

# ... (Include acquire_lock, release_lock from previous steps) ...
acquire_lock() {
    if [ -f "$LOCK_FILE" ]; then
        if kill -0 $(cat "$LOCK_FILE") 2>/dev/null; then
            exit 1
        else
            rm "$LOCK_FILE"
        fi
    fi
    echo $$ > "$LOCK_FILE"
}

release_lock() {
    rm -f "$LOCK_FILE"
}
