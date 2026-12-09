#!/usr/bin/env bash

# ============================================================
# GIT EXPOSURE
# Interactive Git Repository Explorer
# Developer: Rama Ahmad - sibermuda.id
# ============================================================

REPO=""
SELECTED_COMMIT=""

# COLORS
RED='\033[1;31m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
CYAN='\033[1;36m'
BLUE='\033[1;34m'
WHITE='\033[1;37m'
GRAY='\033[0;37m'
RESET='\033[0m'

# ============================================================
# HEADER
# ============================================================

header() {
    clear

    echo -e "${RED}"
    echo "   ██████╗ ██╗████████╗"
    echo "  ██╔════╝ ██║╚══██╔══╝"
    echo "  ██║  ███╗██║   ██║"
    echo "  ██║   ██║██║   ██║"
    echo "  ╚██████╔╝██║   ██║"
    echo "   ╚═════╝ ╚═╝   ╚═╝"
    echo
    echo "  ███████╗██╗  ██╗██████╗"
    echo "  ██╔════╝╚██╗██╔╝██╔══██╗"
    echo "  █████╗   ╚███╔╝ ██████╔╝"
    echo "  ██╔══╝   ██╔██╗ ██╔═══╝"
    echo "  ███████╗██╔╝ ██╗██║"
    echo "  ╚══════╝╚═╝  ╚═╝╚═╝"
    echo -e "${RESET}"

    echo -e "       ${YELLOW}GIT EXPOSURE${RESET}"
    echo -e "  ${GRAY}Interactive Git Repository Explorer${RESET}"
    echo -e "  ${WHITE}Author:${RESET} ${WHITE}Rama Ahmad${RESET} - ${WHITE}sibermuda.id${RESET}"
    echo -e "  ${BLUE}Repository:${RESET} ${WHITE}${REPO}${RESET}"
    echo -e "${CYAN}============================================================${RESET}"
}

error() {
    echo -e "${RED}[!] $1${RESET}"
}

success() {
    echo -e "${GREEN}[+] $1${RESET}"
}

pause() {
    echo
    read -rp "Press Enter to continue..."
}

# ============================================================
# INITIALIZE REPOSITORY
# ============================================================

init_repo() {
    local input="${1:-.}"

    if ! command -v git >/dev/null 2>&1; then
        error "Git is not installed."
        exit 1
    fi

    REPO="$(git -C "$input" rev-parse --show-toplevel 2>/dev/null)"

    if [[ -z "$REPO" ]]; then
        error "Invalid Git repository: $input"
        exit 1
    fi
}

# ============================================================
# COMMIT SELECTION
# ============================================================

select_commit() {
    local input
    local count
    local i

    local -a COMMIT_HASHES
    local -a COMMIT_DATES
    local -a COMMIT_SUBJECTS

    while true; do
        header

        echo
        echo -e "${YELLOW}  COMMIT HISTORY${RESET}"
        echo -e "${CYAN}------------------------------------------------------------${RESET}"

        COMMIT_HASHES=()
        COMMIT_DATES=()
        COMMIT_SUBJECTS=()

        mapfile -t COMMIT_HASHES < <(
            git -C "$REPO" log HEAD --format='%H'
        )

        mapfile -t COMMIT_DATES < <(
            git -C "$REPO" log HEAD --date=short --format='%ad'
        )

        mapfile -t COMMIT_SUBJECTS < <(
            git -C "$REPO" log HEAD --format='%s'
        )

        count=${#COMMIT_HASHES[@]}

        if (( count == 0 )); then
            error "No commits found."
            exit 1
        fi

        for ((i=0; i<count; i++)); do
            printf "  ${GREEN}[%d]${RESET} %s - %s\n" \
                "$((i + 1))" \
                "${COMMIT_DATES[$i]}" \
                "${COMMIT_SUBJECTS[$i]}"
        done

        echo -e "${CYAN}------------------------------------------------------------${RESET}"
        echo
        echo -e "${WHITE}  SELECT SNAPSHOT${RESET}"
        echo
        echo "  Enter commit number or paste commit hash."
        echo -e "  ${RED}q${RESET} = Exit"
        echo

        read -rp "$(echo -e "${CYAN}gitexposure>${RESET} ")" input

        case "$input" in
            q|Q)
                exit 0
                ;;
            "")
                continue
                ;;
        esac

        # Select by number
        if [[ "$input" =~ ^[0-9]+$ ]]; then
            if (( input >= 1 && input <= count )); then
                SELECTED_COMMIT="${COMMIT_HASHES[$((input - 1))]}"
                return 0
            else
                error "Commit number out of range."
                sleep 1
                continue
            fi
        fi

        # Select by hash
        if git -C "$REPO" cat-file -e "${input}^{commit}" 2>/dev/null; then
            SELECTED_COMMIT="$(
                git -C "$REPO" rev-parse "${input}^{commit}"
            )"
            return 0
        fi

        error "Invalid commit number or hash."
        sleep 1
    done
}

# ============================================================
# COMMIT INFORMATION
# ============================================================

show_commit_info() {
    header

    echo
    echo -e "${YELLOW}  COMMIT INFORMATION${RESET}"
    echo -e "${CYAN}------------------------------------------------------------${RESET}"

    local hash author email date subject

    hash="$(git -C "$REPO" show -s --format='%H' "$SELECTED_COMMIT")"
    author="$(git -C "$REPO" show -s --format='%an' "$SELECTED_COMMIT")"
    email="$(git -C "$REPO" show -s --format='%ae' "$SELECTED_COMMIT")"
    date="$(git -C "$REPO" show -s --format='%ai' "$SELECTED_COMMIT")"
    subject="$(git -C "$REPO" show -s --format='%s' "$SELECTED_COMMIT")"

    echo -e " ${WHITE}Hash:${RESET}     $hash"
    echo -e " ${WHITE}Author:${RESET}   $author <$email>"
    echo -e " ${WHITE}Date:${RESET}     $date"
    echo -e " ${WHITE}Subject:${RESET}  $subject"

    echo -e "${CYAN}------------------------------------------------------------${RESET}"
}

# ============================================================
# FILE VIEWER
# ============================================================

view_file() {
    local filepath="$1"

    header

    echo -e "${YELLOW}  FILE VIEWER${RESET}"
    echo -e "${CYAN}------------------------------------------------------------${RESET}"
    echo " File: $filepath"
    echo " Commit: ${SELECTED_COMMIT:0:12}"
    echo

    if ! git -C "$REPO" cat-file -e "$SELECTED_COMMIT:$filepath" 2>/dev/null; then
        error "File not found."
        pause
        return
    fi

    if [[ "$(git -C "$REPO" cat-file -t "$SELECTED_COMMIT:$filepath" 2>/dev/null)" != "blob" ]]; then
        error "Not a regular file."
        pause
        return
    fi

    git -C "$REPO" show "$SELECTED_COMMIT:$filepath" | less -R
    pause
}

# ============================================================
# TREE BROWSER
# ============================================================

browse_files() {
    local current_path=""
    local choice
    local entry
    local metadata
    local name
    local type
    local tree_target
    local index

    local -a entries
    local -a types

    while true; do
        header

        echo -e "${YELLOW}  SNAPSHOT TREE BROWSER${RESET}"
        echo -e "${CYAN}------------------------------------------------------------${RESET}"
        echo -e " Commit: ${GREEN}${SELECTED_COMMIT:0:12}${RESET}"
        echo -e " Path:   ${BLUE}/${current_path}${RESET}"
        echo

        entries=()
        types=()

        tree_target="$SELECTED_COMMIT"

        if [[ -n "$current_path" ]]; then
            tree_target="$SELECTED_COMMIT:$current_path"
        fi

        while IFS=$'\t' read -r metadata name; do
            [[ -z "$metadata" ]] && continue

            type="$(awk '{print $2}' <<< "$metadata")"

            entries+=("$name")
            types+=("$type")
        done < <(git -C "$REPO" ls-tree "$tree_target" 2>/dev/null)

        if [[ -n "$current_path" ]]; then
            echo -e " ${YELLOW}[0]${RESET} .. (Parent directory)"
        else
            echo -e " ${YELLOW}[0]${RESET} Return to menu"
        fi

        for ((index=0; index<${#entries[@]}; index++)); do
            if [[ "${types[$index]}" == "tree" ]]; then
                echo -e " ${BLUE}[$((index + 1))] [DIR]${RESET}  ${entries[$index]}"
            else
                echo -e " ${GREEN}[$((index + 1))] [FILE]${RESET} ${entries[$index]}"
            fi
        done

        echo
        echo -e "${CYAN}------------------------------------------------------------${RESET}"

        read -rp "$(echo -e "${CYAN}browse>${RESET} ")" choice

        if [[ "$choice" == "0" ]]; then
            if [[ -z "$current_path" ]]; then
                return
            fi

            if [[ "$current_path" == */* ]]; then
                current_path="${current_path%/*}"
            else
                current_path=""
            fi

            continue
        fi

        if [[ "$choice" =~ ^[0-9]+$ ]]; then
            index=$((choice - 1))

            if (( index < 0 || index >= ${#entries[@]} )); then
                error "Invalid selection."
                sleep 1
                continue
            fi

            entry="${entries[$index]}"

            if [[ "${types[$index]}" == "tree" ]]; then
                if [[ -n "$current_path" ]]; then
                    current_path="$current_path/$entry"
                else
                    current_path="$entry"
                fi
            else
                if [[ -n "$current_path" ]]; then
                    view_file "$current_path/$entry"
                else
                    view_file "$entry"
                fi
            fi
        else
            error "Invalid input."
            sleep 1
        fi
    done
}

# ============================================================
# PARENT COMMITS
# ============================================================

show_parents() {
    header

    echo -e "${YELLOW}  PARENT COMMITS${RESET}"
    echo -e "${CYAN}------------------------------------------------------------${RESET}"

    local parents
    parents="$(git -C "$REPO" show -s --format='%P' "$SELECTED_COMMIT")"

    if [[ -z "$parents" ]]; then
        echo " This commit has no parent."
    else
        for parent in $parents; do
            git -C "$REPO" show -s \
                --format='Hash: %H%nDate: %ai%nAuthor: %an%nSubject: %s%n' \
                "$parent"
            echo
        done
    fi

    pause
}

# ============================================================
# COMMIT HISTORY
# ============================================================

show_history() {
    header

    echo -e "${YELLOW}  COMMIT HISTORY${RESET}"
    echo -e "${CYAN}------------------------------------------------------------${RESET}"

    git -C "$REPO" --no-pager log "$SELECTED_COMMIT" \
        --date=short \
        --format='%C(cyan)%h%C(reset) | %ad | %an | %s' | less -R

    pause
}

# ============================================================
# SEARCH FILES
# ============================================================

search_files() {
    header

    echo -e "${YELLOW}  FILE SEARCH${RESET}"
    echo -e "${CYAN}------------------------------------------------------------${RESET}"

    read -rp "Filename keyword: " keyword

    [[ -z "$keyword" ]] && return

    echo
    git -C "$REPO" ls-tree -r --name-only "$SELECTED_COMMIT" |
        grep -iF -- "$keyword" || true

    pause
}

# ============================================================
# COMMIT DIFF
# ============================================================

show_diff() {
    header

    echo -e "${YELLOW}  COMMIT DIFF${RESET}"
    echo -e "${CYAN}------------------------------------------------------------${RESET}"

    local parent
    parent="$(git -C "$REPO" rev-parse "$SELECTED_COMMIT^1" 2>/dev/null)"

    if [[ -z "$parent" ]]; then
        error "This commit has no parent."
        pause
        return
    fi

    echo " Parent: $parent"
    echo " Commit: $SELECTED_COMMIT"
    echo

    git -C "$REPO" diff "$parent" "$SELECTED_COMMIT" --stat

    echo
    read -rp "Show full diff? (y/N): " answer

    if [[ "$answer" =~ ^[Yy]$ ]]; then
        git -C "$REPO" --no-pager diff "$parent" "$SELECTED_COMMIT" | less -R
    fi

    pause
}

# ============================================================
# OBJECT INSPECTOR
# ============================================================

object_inspector() {
    header

    echo -e "${YELLOW}  OBJECT INSPECTOR${RESET}"
    echo -e "${CYAN}------------------------------------------------------------${RESET}"

    read -rp "Enter Git object hash: " object

    [[ -z "$object" ]] && return

    local type
    type="$(git -C "$REPO" cat-file -t "$object" 2>/dev/null)"

    if [[ -z "$type" ]]; then
        error "Object not found."
        pause
        return
    fi

    echo
    echo " Type: $type"
    echo " Size: $(git -C "$REPO" cat-file -s "$object") bytes"

    echo
    read -rp "Display object content? (y/N): " answer

    if [[ "$answer" =~ ^[Yy]$ ]]; then
        git -C "$REPO" cat-file -p "$object" | less -R
    fi

    pause
}

# ============================================================
# SNAPSHOT MENU
# ============================================================

snapshot_menu() {
    while true; do
        show_commit_info

        echo
        echo -e "${YELLOW}  MAIN MENU${RESET}"
        echo
        echo -e "  ${CYAN}[1]${RESET} Browse TREE"
        echo -e "  ${CYAN}[2]${RESET} Parent commits"
        echo -e "  ${CYAN}[3]${RESET} Commit history"
        echo -e "  ${CYAN}[4]${RESET} Search files"
        echo -e "  ${CYAN}[5]${RESET} View commit DIFF"
        echo -e "  ${CYAN}[6]${RESET} Object inspector"
        echo -e "  ${CYAN}[7]${RESET} Refresh HEAD"
        echo -e "  ${CYAN}[8]${RESET} Select another commit"
        echo -e "  ${RED}[0]${RESET} Exit"

        echo
        echo -e "${CYAN}============================================================${RESET}"

        read -rp "$(echo -e "${GREEN}gitexposure>${RESET} ")" choice

        case "$choice" in
            1) browse_files ;;
            2) show_parents ;;
            3) show_history ;;
            4) search_files ;;
            5) show_diff ;;
            6) object_inspector ;;
            7)
                SELECTED_COMMIT="$(git -C "$REPO" rev-parse HEAD 2>/dev/null)"
                ;;
            8)
                return
                ;;
            0)
                exit 0
                ;;
            *)
                error "Invalid option."
                sleep 1
                ;;
        esac
    done
}

# ============================================================
# MAIN
# ============================================================

main() {
    init_repo "${1:-.}"

    while true; do
        select_commit
        snapshot_menu
    done
}

main "$@"
