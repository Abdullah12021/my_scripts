#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# findprog — Find ANY installed program, no matter how it was installed
# Usage: findprog <program-name>
# ─────────────────────────────────────────────────────────────────────────────

# ── Colors ────────────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
DIM='\033[2m'
RESET='\033[0m'

# ── Helpers ───────────────────────────────────────────────────────────────────
found_anything=false

header() {
    echo -e "\n${BOLD}${BLUE}━━━ $1 ${RESET}${DIM}$2${RESET}"
}

hit() {
    echo -e "  ${GREEN}✔${RESET}  $1"
    found_anything=true
}

miss() {
    echo -e "  ${DIM}✘  $1${RESET}"
}

# ── Usage ─────────────────────────────────────────────────────────────────────
if [[ -z "$1" ]]; then
    echo -e "${BOLD}Usage:${RESET} findprog <program-name>"
    echo -e "${DIM}Example: findprog flyline${RESET}"
    exit 1
fi

PROG="$1"
echo -e "\n${BOLD}${CYAN}🔍 Searching for:${RESET} ${BOLD}${PROG}${RESET}"
echo -e "${DIM}────────────────────────────────────────────────────${RESET}"

# ─────────────────────────────────────────────────────────────────────────────
# 1. Executable binary in $PATH
# ─────────────────────────────────────────────────────────────────────────────
header "Binary in \$PATH" "(which / command -v)"
result=$(command -v "$PROG" 2>/dev/null)
if [[ -n "$result" ]]; then
    hit "Found at: ${BOLD}$result${RESET}"
    # also show if it's a symlink
    if [[ -L "$result" ]]; then
        real=$(readlink -f "$result")
        echo -e "     ${DIM}→ symlink to: $real${RESET}"
    fi
else
    miss "Not found in PATH"
fi

# ─────────────────────────────────────────────────────────────────────────────
# 2. Shell alias (requires interactive shell)
# ─────────────────────────────────────────────────────────────────────────────
header "Shell Alias" "(defined in .bashrc / .zshrc)"
alias_result=$(bash -i -c "alias $PROG 2>/dev/null" 2>/dev/null)
if [[ -n "$alias_result" ]]; then
    hit "$alias_result"
else
    miss "Not an alias"
fi

# ─────────────────────────────────────────────────────────────────────────────
# 3. Shell function (in bashrc/zshrc/scripts)
# ─────────────────────────────────────────────────────────────────────────────
header "Shell Function" "(defined in .bashrc or sourced scripts)"
fn_result=$(bash -i -c "declare -f $PROG 2>/dev/null" 2>/dev/null | head -3)
if [[ -n "$fn_result" ]]; then
    hit "Shell function found:"
    echo -e "     ${DIM}$fn_result${RESET}"
    echo -e "     ${DIM}...${RESET}"
else
    miss "Not a shell function"
fi

# ─────────────────────────────────────────────────────────────────────────────
# 4. Bash builtin (native or dynamically loaded like flyline)
# ─────────────────────────────────────────────────────────────────────────────
header "Bash Builtin" "(native built-in or loaded via 'enable -f')"
builtin_result=$(bash -i -c "enable | grep -w $PROG 2>/dev/null" 2>/dev/null)
if [[ -n "$builtin_result" ]]; then
    hit "Registered as bash builtin: ${BOLD}$builtin_result${RESET}"
    # Try to find the .so it was loaded from in .bashrc
    so_path=$(grep -s "enable.*$PROG" "$HOME/.bashrc" "$HOME/.bash_profile" \
              "$HOME/.profile" 2>/dev/null | grep -oP '(?<=enable -f )\S+' | head -1)
    if [[ -n "$so_path" ]]; then
        echo -e "     ${DIM}→ loaded from .so: $so_path${RESET}"
        [[ -f "$so_path" ]] && echo -e "     ${DIM}→ file exists: ✔${RESET}" \
                             || echo -e "     ${YELLOW}→ WARNING: .so file not found at that path!${RESET}"
    fi
else
    miss "Not a bash builtin"
fi

# ─────────────────────────────────────────────────────────────────────────────
# 5. Defined in .bashrc / .zshrc / shell config files
# ─────────────────────────────────────────────────────────────────────────────
header "Shell Config Files" "(.bashrc, .zshrc, .bash_profile, .profile, .zprofile)"
configs=("$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.profile"
         "$HOME/.zshrc" "$HOME/.zprofile" "$HOME/.config/fish/config.fish")
config_hit=false
for cfg in "${configs[@]}"; do
    if [[ -f "$cfg" ]]; then
        matches=$(grep -n "$PROG" "$cfg" 2>/dev/null)
        if [[ -n "$matches" ]]; then
            hit "Found in ${BOLD}$cfg${RESET}:"
            echo "$matches" | while IFS= read -r line; do
                echo -e "     ${DIM}$line${RESET}"
            done
            config_hit=true
        fi
    fi
done
[[ "$config_hit" == false ]] && miss "Not mentioned in any shell config"

# ─────────────────────────────────────────────────────────────────────────────
# 6. Pacman / AUR (Arch Linux)
# ─────────────────────────────────────────────────────────────────────────────
header "Pacman / AUR Package" "(pacman -Qs)"
if command -v pacman &>/dev/null; then
    pkg_result=$(pacman -Qs "^$PROG$" 2>/dev/null | head -4)
    if [[ -z "$pkg_result" ]]; then
        # fuzzy match
        pkg_result=$(pacman -Qs "$PROG" 2>/dev/null | head -4)
    fi
    if [[ -n "$pkg_result" ]]; then
        hit "Found as pacman package:"
        echo "$pkg_result" | while IFS= read -r line; do
            echo -e "     ${DIM}$line${RESET}"
        done
        # Show files owned by this package
        pkg_files=$(pacman -Ql "$PROG" 2>/dev/null | grep -E "bin|sbin" | head -5)
        if [[ -n "$pkg_files" ]]; then
            echo -e "     ${DIM}Binary files:${RESET}"
            echo "$pkg_files" | while IFS= read -r line; do
                echo -e "     ${DIM}  $line${RESET}"
            done
        fi
    else
        miss "Not a pacman/AUR package"
    fi
else
    miss "pacman not available"
fi

# ─────────────────────────────────────────────────────────────────────────────
# 7. Flatpak
# ─────────────────────────────────────────────────────────────────────────────
header "Flatpak" ""
if command -v flatpak &>/dev/null; then
    flat_result=$(flatpak list 2>/dev/null | grep -i "$PROG" | head -3)
    if [[ -n "$flat_result" ]]; then
        hit "Found as Flatpak:"
        echo "$flat_result" | while IFS= read -r line; do
            echo -e "     ${DIM}$line${RESET}"
        done
    else
        miss "Not installed via Flatpak"
    fi
else
    miss "Flatpak not available"
fi

# ─────────────────────────────────────────────────────────────────────────────
# 8. Snap
# ─────────────────────────────────────────────────────────────────────────────
header "Snap" ""
if command -v snap &>/dev/null; then
    snap_result=$(snap list 2>/dev/null | grep -i "$PROG" | head -3)
    if [[ -n "$snap_result" ]]; then
        hit "Found as Snap package:"
        echo "$snap_result" | while IFS= read -r line; do
            echo -e "     ${DIM}$line${RESET}"
        done
    else
        miss "Not installed via Snap"
    fi
else
    miss "Snap not available"
fi

# ─────────────────────────────────────────────────────────────────────────────
# 9. npm global packages
# ─────────────────────────────────────────────────────────────────────────────
header "npm Global Package" ""
if command -v npm &>/dev/null; then
    npm_result=$(npm list -g --depth=0 2>/dev/null | grep -i "$PROG" | head -3)
    if [[ -n "$npm_result" ]]; then
        hit "Found in npm global packages:"
        echo -e "     ${DIM}$npm_result${RESET}"
    else
        miss "Not in npm global packages"
    fi
else
    miss "npm not available"
fi

# ─────────────────────────────────────────────────────────────────────────────
# 10. Python pip packages
# ─────────────────────────────────────────────────────────────────────────────
header "Python pip Package" ""
pip_found=false
for pip_cmd in pip pip3 pipx; do
    if command -v "$pip_cmd" &>/dev/null; then
        pip_result=$($pip_cmd show "$PROG" 2>/dev/null | grep -E "^Name:|^Location:|^Version:" | head -3)
        if [[ -n "$pip_result" ]]; then
            hit "Found via ${BOLD}$pip_cmd${RESET}:"
            echo "$pip_result" | while IFS= read -r line; do
                echo -e "     ${DIM}$line${RESET}"
            done
            pip_found=true
        fi
    fi
done
[[ "$pip_found" == false ]] && miss "Not a pip/pipx package"

# ─────────────────────────────────────────────────────────────────────────────
# 11. Cargo (Rust)
# ─────────────────────────────────────────────────────────────────────────────
header "Cargo (Rust)" ""
if [[ -d "$HOME/.cargo/bin" ]]; then
    cargo_result=$(ls "$HOME/.cargo/bin/" 2>/dev/null | grep -i "$PROG" | head -5)
    if [[ -n "$cargo_result" ]]; then
        hit "Found in ~/.cargo/bin:"
        echo "$cargo_result" | while IFS= read -r line; do
            echo -e "     ${DIM}~/.cargo/bin/$line${RESET}"
        done
    else
        miss "Not in ~/.cargo/bin"
    fi
else
    miss "~/.cargo/bin not found"
fi

# ─────────────────────────────────────────────────────────────────────────────
# 12. Shared library (.so) — for plugins like flyline
# ─────────────────────────────────────────────────────────────────────────────
header "Shared Library (.so)" "(for plugin-style installs like flyline)"
so_results=$(find /usr/lib /usr/local/lib "$HOME/.local/lib" /opt \
             -name "*${PROG}*" 2>/dev/null | grep -E "\.so" | head -5)
if [[ -n "$so_results" ]]; then
    hit "Found .so library files:"
    echo "$so_results" | while IFS= read -r line; do
        echo -e "     ${DIM}$line${RESET}"
    done
else
    miss "No .so library found"
fi

# ─────────────────────────────────────────────────────────────────────────────
# 13. AppImage / standalone binaries in common dirs
# ─────────────────────────────────────────────────────────────────────────────
header "AppImage / Standalone Binary" "(~/Applications, ~/bin, ~/.local/bin, /opt)"
standalone_dirs=("$HOME/Applications" "$HOME/bin" "$HOME/.local/bin"
                 "/opt" "/usr/local/bin" "$HOME/app")
standalone_hit=false
for dir in "${standalone_dirs[@]}"; do
    if [[ -d "$dir" ]]; then
        matches=$(find "$dir" -maxdepth 2 -iname "*${PROG}*" 2>/dev/null | head -3)
        if [[ -n "$matches" ]]; then
            hit "Found in ${BOLD}$dir${RESET}:"
            echo "$matches" | while IFS= read -r line; do
                echo -e "     ${DIM}$line${RESET}"
            done
            standalone_hit=true
        fi
    fi
done
[[ "$standalone_hit" == false ]] && miss "Not found in common standalone dirs"

# ─────────────────────────────────────────────────────────────────────────────
# 14. Systemd service
# ─────────────────────────────────────────────────────────────────────────────
header "Systemd Service" ""
if command -v systemctl &>/dev/null; then
    svc_result=$(systemctl list-units --all 2>/dev/null | grep -i "$PROG" | head -3)
    if [[ -n "$svc_result" ]]; then
        hit "Found as systemd service:"
        echo "$svc_result" | while IFS= read -r line; do
            echo -e "     ${DIM}$line${RESET}"
        done
    else
        miss "Not a systemd service"
    fi
else
    miss "systemctl not available"
fi

# ─────────────────────────────────────────────────────────────────────────────
# 15. Live process / mapped in running bash (/proc)
# ─────────────────────────────────────────────────────────────────────────────
header "Live Process / Loaded in Memory" "(/proc/\$\$/maps)"
proc_result=$(grep -i "$PROG" /proc/$$/maps 2>/dev/null | awk '{print $6}' | sort -u | head -5)
if [[ -n "$proc_result" ]]; then
    hit "Loaded in current shell process:"
    echo "$proc_result" | while IFS= read -r line; do
        echo -e "     ${DIM}$line${RESET}"
    done
else
    miss "Not loaded in current shell process"
fi

# ─────────────────────────────────────────────────────────────────────────────
# Final summary
# ─────────────────────────────────────────────────────────────────────────────
echo -e "\n${DIM}────────────────────────────────────────────────────${RESET}"
if [[ "$found_anything" == true ]]; then
    echo -e "${GREEN}${BOLD}✔ '$PROG' was found on your system (see above).${RESET}\n"
else
    echo -e "${RED}${BOLD}✘ '$PROG' was NOT found anywhere on this system.${RESET}\n"
fi
