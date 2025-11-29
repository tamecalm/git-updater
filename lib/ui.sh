#!/bin/bash

# Get terminal dimensions
get_term_size() {
    TERM_ROWS=$(tput lines)
    TERM_COLS=$(tput cols)
    CENTER_ROW=$((TERM_ROWS / 2))
    CENTER_COL=$((TERM_COLS / 2))
}

# Clear screen and hide cursor for clean UI
setup_term() {
    tput civis # Hide cursor
    clear
}

# Restore cursor on exit
restore_term() {
    tput cnorm # Show cursor
    echo ""
}

# Print text centered horizontally
# Usage: print_centered "Text" "ColorCode" [RowOffset]
print_centered() {
    local text="$1"
    local color="${2:-$CLR_RESET}"
    local row_offset="${3:-0}"
    
    get_term_size
    
    local text_len=${#text}
    local start_col=$(( (TERM_COLS - text_len) / 2 ))
    local target_row=$(( CENTER_ROW + row_offset ))

    # Ensure we don't print off-screen
    if [ $target_row -ge 0 ] && [ $target_row -le $TERM_ROWS ]; then
        tput cup $target_row $start_col
        echo -e "${color}${text}${CLR_RESET}"
    fi
}

# specific style for the header
draw_header() {
    clear
    print_centered "GIT MASS UPDATER" "$CLR_BLUE$CLR_BOLD" -2
    print_centered "Scanning: $PROJECTS_DIR" "$CLR_GRAY" -1
}
