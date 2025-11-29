#!/bin/bash

# 1. PATH RESOLUTION
CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$CURRENT_DIR")"

# 2. LOAD .ENV (Feature 9)
if [ -f "$PROJECT_ROOT/.env" ]; then
    source "$PROJECT_ROOT/.env"
fi

# 3. CORE CONFIG
PROJECTS_DIR=~ 
LOG_DIR="$PROJECT_ROOT/logs"
LOG_FILE="$LOG_DIR/update_$(date +%Y-%m-%d).log"
REPORT_FILE="$PROJECT_ROOT/report.json"

# Safety & Features
LOCK_FILE="/tmp/git_updater.lock"
TIMEOUT_SEC=20
MAX_RETRIES=2
ENABLE_PRUNE=true
ENABLE_STASH=true
ENFORCE_BRANCH="main"

# 4. UI COLORS
CLR_RED='\033[0;31m'
CLR_GREEN='\033[0;32m'
CLR_BLUE='\033[0;34m'
CLR_YELLOW='\033[1;33m'
CLR_GRAY='\033[0;90m'
CLR_BOLD='\033[1m'
CLR_RESET='\033[0m'
