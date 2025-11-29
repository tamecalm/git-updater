#!/bin/bash

# Global variable to store spinner PID
SPIN_PID=""

start_spinner() {
    local message="$1"
    
    # Calculate position for spinner (Centered, slightly below header)
    get_term_size
    local row=$((CENTER_ROW + 1))
    # We create a subshell function to run the animation
    (
        local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
        while true; do
            for frame in "${frames[@]}"; do
                # Calculate center for the specific message + spinner
                local total_str="$frame $message"
                local len=${#total_str}
                local col=$(( (TERM_COLS - len) / 2 ))
                
                tput cup $row $col
                echo -ne "${CLR_BLUE}${frame}${CLR_RESET} ${message}"
                sleep 0.1
            done
        done
    ) &
    
    SPIN_PID=$!
}

stop_spinner() {
    local status="$1" # 0 for success, 1 for error, 2 for warn
    local message="$2"
    
    # Kill the spinner process
    if [ -n "$SPIN_PID" ]; then
        kill "$SPIN_PID" 2>/dev/null
        wait "$SPIN_PID" 2>/dev/null
    fi

    get_term_size
    local row=$((CENTER_ROW + 1))
    local icon=""
    local color=""

    case $status in
        0) icon="$SYM_CHECK"; color="$CLR_GREEN" ;;
        1) icon="$SYM_CROSS"; color="$CLR_RED" ;;
        2) icon="$SYM_WARN"; color="$CLR_YELLOW" ;;
    esac

    local total_str="$icon $message"
    local len=${#total_str}
    local col=$(( (TERM_COLS - len) / 2 ))

    # Overwrite the spinner line with the final status
    tput cup $row 0
    tput el # Clear the line first
    tput cup $row $col
    echo -e "${color}${icon} ${message}${CLR_RESET}"
    
    # Pause briefly so the user sees the result before the next repo
    sleep 0.8
}
