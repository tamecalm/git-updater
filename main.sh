#!/bin/bash

# Resolve Paths
BASE_DIR="$(dirname "$(readlink -f "$0")")"

# Load Modules
source "$BASE_DIR/config/settings.sh"
source "$BASE_DIR/lib/utils.sh"
source "$BASE_DIR/lib/ui.sh"
source "$BASE_DIR/lib/spinner.sh"
source "$BASE_DIR/lib/git_ops.sh"

# ==========================================
# FEATURE 10: SELF-UPDATE MECHANISM
# ==========================================
self_update() {
    if [ "$AUTO_UPDATE_SCRIPT" != "true" ]; then return; fi
    
    cd "$PROJECT_ROOT" || return
    
    # Check if we are inside a git repo
    if [ -d ".git" ]; then
        wait_for_internet
        git fetch origin "$SCRIPT_REPO_BRANCH" &>/dev/null
        
        LOCAL=$(git rev-parse HEAD)
        REMOTE=$(git rev-parse @{u})
        
        if [ "$LOCAL" != "$REMOTE" ]; then
            echo -e "${CLR_BLUE}System Update Detected. Applying...${CLR_RESET}"
            git pull origin "$SCRIPT_REPO_BRANCH" &>/dev/null
            echo -e "${CLR_GREEN}Update Complete. Restarting...${CLR_RESET}"
            exec "$0" "$@" # Restart script
        fi
    fi
}

# Cleanup Trap
cleanup() {
    [ -n "$SPIN_PID" ] && kill "$SPIN_PID" 2>/dev/null
    restore_term
    release_lock
}
trap cleanup EXIT INT TERM

# 1. Run Self Update Check
self_update

# 2. Standard Init
acquire_lock
# check_requirements (Optional: removed to rely on run_with_retry)

total=0; updated=0; failed=0; skipped=0

setup_term

# 3. Main Loop
for dir in "$PROJECTS_DIR"/*; do
    if [ -d "$dir/.git" ]; then
        repo_name=$(basename "$dir")
        total=$((total + 1))

        draw_header
        
        start_spinner "Checking $repo_name..."
        
        update_repo "$dir"
        status=$?
        
        case $status in
            0) 
                stop_spinner 0 "$repo_name: Updated"
                updated=$((updated + 1))
                append_to_report "$repo_name" "updated" "$dir"
                ;;
            1) 
                stop_spinner 1 "$repo_name: Failed" 
                failed=$((failed + 1))
                append_to_report "$repo_name" "failed" "$dir"
                ;;
            2) 
                stop_spinner 2 "$repo_name: Skipped"
                skipped=$((skipped + 1))
                append_to_report "$repo_name" "skipped" "$dir"
                ;;
            3) 
                stop_spinner 0 "$repo_name: Up to date"
                ;;
        esac
    fi
done

# 4. Final Reporting
# Send Telegram
if [ "$failed" -gt 0 ] || [ "$updated" -gt 0 ]; then
    start_spinner "Sending Report..."
    send_telegram_summary $total $updated $failed
    stop_spinner 0 "Report Sent"
fi

# Summary Display
clear
print_centered "UPDATE SUMMARY" "$CLR_BLUE$CLR_BOLD" -3
print_centered "════════════════════" "$CLR_GRAY" -2
print_centered "Total:   $total" "$CLR_RESET" -1
print_centered "Updated: $updated" "$CLR_GREEN" 0
print_centered "Skipped: $skipped" "$CLR_YELLOW" 1
print_centered "Failed:  $failed" "$CLR_RED" 2

if [ $failed -gt 0 ]; then
    print_centered "Check logs at logs/" "$CLR_RED" 4
fi

tput cup $(tput lines) 0
