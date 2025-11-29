#!/bin/bash

# ==========================================
# HELPER: RUN HOOKS (Feature 3)
# ==========================================
run_post_hooks() {
    local dir="$1"
    
    # Go Hook
    if [ -f "go.mod" ]; then
        log_event "INFO" "Running 'go mod tidy' for $dir"
        if command -v go &>/dev/null; then
            timeout 10 go mod tidy >> "$LOG_FILE" 2>&1
        fi
    fi

    # Node Hook (Example)
    if [ -f "package.json" ]; then
        # log_event "INFO" "Running 'npm install'..."
        # timeout 30 npm install >> "$LOG_FILE" 2>&1
        : # specific logic can be added here
    fi
}

# ==========================================
# MAIN UPDATE LOGIC
# ==========================================
update_repo() {
    local dir="$1"
    cd "$dir" || return 1

    log_event "INFO" "Processing $dir"

    # FEATURE 4: Branch Enforcing
    local current_branch
    current_branch=$(git branch --show-current 2>/dev/null)
    
    # If config requires 'main' and we are on 'dev', warn or switch
    # For safety, we currently just log/warn if detached
    if [ -z "$current_branch" ]; then
        log_event "WARN" "Repo in detached HEAD state"
        return 1
    fi

    # FEATURE 2: Smart Stash & Pop
    local stashed=0
    if ! git diff-index --quiet HEAD -- 2>/dev/null; then
        if [ "$ENABLE_STASH" = "true" ]; then
            log_event "INFO" "Uncommitted changes detected. Stashing..."
            git stash push -m "Auto-stash by GitUpdater" >> "$LOG_FILE" 2>&1
            stashed=1
        else
            log_event "WARN" "Skipped due to uncommitted changes"
            return 2 # Skipped
        fi
    fi

    # FEATURE 5: Remote Prune (Clean up deleted branches)
    local fetch_opts=""
    if [ "$ENABLE_PRUNE" = "true" ]; then
        fetch_opts="--prune"
    fi

    # Fetch
    if ! run_with_retry "git fetch origin $fetch_opts $current_branch &>/dev/null"; then
        log_event "ERROR" "Fetch failed"
        [ $stashed -eq 1 ] && git stash pop >> "$LOG_FILE" 2>&1
        return 1
    fi

    local local_hash remote_hash
    local_hash=$(git rev-parse @)
    remote_hash=$(git rev-parse @{u} 2>/dev/null)

    if [ "$local_hash" = "$remote_hash" ]; then
        log_event "INFO" "Up to date"
        [ $stashed -eq 1 ] && git stash pop >> "$LOG_FILE" 2>&1
        return 3 # No updates
    fi

    # Pull
    if timeout "$TIMEOUT_SEC" git pull origin "$current_branch" &>/dev/null; then
        log_event "INFO" "Updated successfully"
        
        # FEATURE 3: Run Hooks after successful update
        run_post_hooks "$dir"
        
        # Restore Stash
        if [ $stashed -eq 1 ]; then
            log_event "INFO" "Restoring stash..."
            git stash pop >> "$LOG_FILE" 2>&1
        fi
        
        return 0 # Success
    else
        log_event "ERROR" "Pull failed"
        [ $stashed -eq 1 ] && git stash pop >> "$LOG_FILE" 2>&1
        return 1
    fi
}
