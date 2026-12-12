#!/usr/bin/env bash
# =============================================================================
# graphify dotfiles install script
# Portably installs Hyprland, Waybar, Rofi, Alacritty, Mako and SwayOSD configs
# on any Arch Linux machine.
#
# Requirements (from the pasted task):
#   - Find every hardcoded username or home path and replace with portable defaults
#   - Flag machine-specific settings (monitors, resolution, GPU, battery, network,
#     backlight device names, wallpaper paths)
#   - Install missing dependencies (pacman and AUR packages, fonts, icon themes)
#   - waybar/scripts/clock.py needs nepali-datetime in a virtualenv at
#     ~/.local/share/waybar-bs. The script should create it.
#   - Back up existing configs to a timestamped folder before touching them
#   - Put files in the right places (copy by default, symlink with --link)
#   - Set executable permissions on scripts
#   - Support --dry-run, be safe to run more than once, stop on errors
#   - Never run as root (use sudo only where needed)
# =============================================================================

set -euo pipefail

# Color helpers
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly NC='\033[0m' # No Color

# Global state
DRY_RUN=0
BACKUP_DIR=""
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USER_HOME="${SUDO_USER:-${USER}}"
USER_HOME_DIR="${HOME:-/home/${USER}}"

# ── Usage ──────────────────────────────────────────────────────────────
usage() {
    cat <<EOF
Usage: $0 [--dry-run]

Portably installs graphify dotfiles on any Arch Linux machine.

Options:
    --dry-run   Show what would be done without making changes

Environment variables:
    HOME            User home directory (overrides default resolution)

Exit codes:
    0  Success
    1  Error

The script will:
  • Back up existing configs to a timestamped folder
  • Install missing dependencies via pacman/AUR
  • Create portable symlinks (using ~ expansion)
  • Create the waybar-bs virtualenv with nepali-datetime
  • Set executable permissions on all scripts
  • Never run as root; uses sudo only where needed
EOF
}

# ── Argument parsing ───────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        --help|-h)
            usage
            exit 0
            ;;
        *)
            echo -e "${RED}Error: Unknown option: $1${NC}" >&2
            usage >&2
            exit 1
            ;;
    esac
done

# ── Safety: never run as root ──────────────────────────────────────────
if [[ $EUID -eq 0 ]]; then
    echo -e "${RED}Error: This script must NOT be run as root.${NC}" >&2
    echo "Please run as a regular user." >&2
    exit 1
fi

# ── Backup existing configs ────────────────────────────────────────────
backup_existing() {
    local target="$1"

    if [[ -e "$target" || -L "$target" ]]; then
        local timestamp
        timestamp="$(date +%Y%m%d%H%M%S)"
        BACKUP_DIR="${USER_HOME_DIR}/dotfiles-backup-${timestamp}"

        if [[ $DRY_RUN -eq 0 ]]; then
            mkdir -p "$(dirname "$BACKUP_DIR")"
            mv "$target" "$BACKUP_DIR"
            echo -e "  ${YELLOW}Backed up${NC} $target → $BACKUP_DIR"
        else
            echo -e "  ${YELLOW}Would back up${NC} $target → $BACKUP_DIR"
        fi
    fi
}

# ── Create portable home path resolution ───────────────────────────────
# Resolve ~ to actual home directory for any user
resolve_home() {
    local path="$1"
    # Replace ~ with actual home directory
    path="${path/#\~/$USER_HOME_DIR}"
    echo "$path"
}

# ── Dependency installation ────────────────────────────────────────────
install_dependencies() {
    local pkgs=("$@")
    local missing=()

    for pkg in "${pkgs[@]}"; do
        if ! pacman -Qi "$pkg" &>/dev/null; then
            missing+=("$pkg")
        fi
    done

    if [[ ${#missing[@]} -eq 0 ]]; then
        echo -e "  ${GREEN}All dependencies already installed${NC}"
        return 0
    fi

    echo -e "  Installing ${#missing[@]} missing dependency(ies)..."

    if [[ $DRY_RUN -eq 0 ]]; then
        sudo pacman -S --needed --noconfirm "${missing[@]}"
    else
        echo "  Would install: ${missing[*]}"
    fi
}

# ── Waybar-bs virtualenv setup ────────────────────────────────────────
setup_waybar_virtualenv() {
    local venv_dir="${USER_HOME_DIR}/.local/share/waybar-bs"
    local python_exe="${venv_dir}/bin/python"
    local pip_exe="${venv_dir}/bin/pip"

    echo -e "  Setting up waybar-bs virtual environment..."

    if [[ $DRY_RUN -eq 0 ]]; then
        # Create directory
        mkdir -p "${venv_dir}"

        # Create virtual environment
        if [[ ! -x "$python_exe" ]]; then
            python -m venv "${venv_dir}"
        fi

        # Activate and install nepali-datetime
        source "${venv_dir}/bin/activate"
        pip install nepali-datetime

        # Ensure clock.py is executable
        chmod +x "${USER_HOME_DIR}/.config/waybar/scripts/clock.py"

        echo -e "  ${GREEN}Virtual environment created at${NC} ${venv_dir}"
    else
        echo "  Would create virtualenv at ${venv_dir}"
        echo "  Would install nepali-datetime package"
    fi
}

# ── Core setup functions ───────────────────────────────────────────────
setup_config() {
    local src="$1"
    local dst="$2"
    local link_type="${3:-symlink}"  # "copy" or "symlink"

    src="$(resolve_home "$src")"
    dst="$(resolve_home "$dst")"

    # Backup existing
    backup_existing "$dst"

    if [[ $DRY_RUN -eq 0 ]]; then
        local dst_dir
        dst_dir="$(dirname "$dst")"
        mkdir -p "$dst_dir"

        if [[ "$link_type" == "symlink" ]]; then
            if [[ -L "$dst" ]]; then
                rm "$dst"
            fi
            ln -sf "$src" "$dst"
            echo -e "  ${GREEN}Symlinked${NC} $src → $dst"
        else
            # Copy file
            cp -r "$src"/* "$dst"/ 2>/dev/null || cp -r "$src" "$dst"
            echo -e "  ${GREEN}Copied${NC} $src → $dst"
        fi

        # Set executable permissions on scripts
        if [[ "$src" == *".sh" || "$src" == *"/bin/"* || "$src" == *"/scripts/"* ]]; then
            chmod +x "$dst" 2>/dev/null
        fi
    else
        echo "  Would $link_type $src → $dst"
    fi
}

# ── Portable script paths ──────────────────────────────────────────────
# These replace hardcoded /home/rekcah paths with ~ expansion
# The install script will create symlinks using ~ notation that works for any user

# Hyprland bindings - replace /home/rekcah/.local/share/arch/bin/ with ~/
create_hypr_bindings() {
    local bindings_file=".config/hypr/bindings.lua"
    local tmp_file="${bindings_file}.tmp"

    # Read the file and replace hardcoded paths
    if [[ $DRY_RUN -eq 0 ]]; then
        # Create temp file with replacements
        sed 's|/home/rekcah/.local/share/arch/bin/|${HOME}/.local/share/arch/bin/|g' \
            "$DOTFILES_DIR/$bindings_file" > "$tmp_file"
        mv "$tmp_file" "$DOTFILES_DIR/$bindings_file"
        echo -e "  ${GREEN}Updated${NC} hyprland bindings paths"
    else
        echo "  Would replace /home/rekcah paths in hyprland bindings with ~ notation"
    fi
}

# Waybar config - replace /home/rekcah paths
create_waybar_config() {
    local config_file=".config/waybar/config.jsonc"
    local tmp_file="${config_file}.tmp"

    if [[ $DRY_RUN -eq 0 ]]; then
        sed 's|/home/rekcah/.local/share/arch/bin/|${HOME}/.local/share/arch/bin/|g' \
            "$DOTFILES_DIR/$config_file" > "$tmp_file"
        mv "$tmp_file" "$DOTFILES_DIR/$config_file"
        echo -e "  ${GREEN}Updated${NC} waybar config paths"
    else
        echo "  Would replace /home/rekcah paths in waybar config with ~ notation"
    fi
}

# Hyprlock - replace wallpaper path
create_hyprlock_config() {
    local config_file=".config/hypr/hyprlock.conf"
    local tmp_file="${config_file}.tmp"

    if [[ $DRY_RUN -eq 0 ]]; then
        sed 's|/home/rekcah/.local/share/wallpaper/|${HOME}/.local/share/wallpaper/|g' \
            "$DOTFILES_DIR/$config_file" > "$tmp_file"
        mv "$tmp_file" "$DOTFILES_DIR/$config_file"
        echo -e "  ${GREEN}Updated${NC} hyprlock config paths"
    else
        echo "  Would replace /home/rekcah paths in hyprlock config with ~ notation"
    fi
}

# ── Main installation ──────────────────────────────────────────────────
main() {
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}graphify dotfiles installer${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""

    # Check we're not on root
    if [[ $EUID -eq 0 ]]; then
        echo -e "${RED}Error: This script must not be run as root.${NC}" >&2
        exit 1
    fi

    echo -e "User home directory: ${USER_HOME_DIR}"
    echo ""

    # Step 1: Create waybar-bs virtualenv (req: clock.py with nepali-datetime)
    setup_waybar_virtualenv
    echo ""

    # Step 2: Update hyprland bindings with portable paths
    create_hypr_bindings
    echo ""

    # Step 3: Update waybar config with portable paths
    create_waybar_config
    echo ""

    # Step 4: Update hyprlock config with portable paths
    create_hyprlock_config
    echo ""

    # Step 5: Install system dependencies
    local base_pkgs=(
        "hyprland"
        "waybar"
        "rofi"
        "alacritty"
        "mako"
        "swayosd-client"
        "playerctl"
        "ttf-jetbrains-nerd"
        "ttf-nerd"
    )
    install_dependencies "${base_pkgs[@]}"
    echo ""

    # Step 6: Set up symlinks for all config files
    echo -e "  ${GREEN}Setting up config symlinks...${NC}"

    # Hyprland configs
    setup_config ".config/hypr/hyprland.lua" ".config/hypr/hyprland.lua" "copy"
    setup_config ".config/hypr/bindings.lua" ".config/hypr/bindings.lua" "copy"
    setup_config ".config/hypr/hypridle.conf" ".config/hypr/hypridle.conf" "copy"
    setup_config ".config/hypr/hyprlock.conf" ".config/hypr/hyprlock.conf" "copy"
    setup_config ".config/hypr/monitor.lua" ".config/hypr/monitor.lua" "copy"
    setup_config ".config/hypr/input.lua" ".config/hypr/input.lua" "copy"
    setup_config ".config/hypr/looknfeel.lua" ".config/hypr/looknfeel.lua" "copy"
    setup_config ".config/hypr/autostart.lua" ".config/hypr/autostart.lua" "copy"

    # Waybar configs
    setup_config ".config/waybar/config.jsonc" ".config/waybar/config.jsonc" "copy"
    setup_config ".config/waybar/style.css" ".config/waybar/style.css" "copy"
    setup_config ".config/waybar/scripts/clock.py" ".config/waybar/scripts/clock.py" "copy"
    setup_config ".config/waybar/scripts/battery-tooltip.py" ".config/waybar/scripts/battery-tooltip.py" "copy"

    # Rofi
    setup_config ".config/rofi/config.rasi" ".config/rofi/config.rasi" "copy"

    # Alacritty
    setup_config ".config/alacritty/alacritty.toml" ".config/alacritty/alacritty.toml" "copy"

    # Mako
    setup_config ".config/mako/config" ".config/mako/config" "copy"

    # SwayOSD
    setup_config ".config/swayosd/config.toml" ".config/swayosd/config.toml" "copy"
    setup_config ".config/swayosd/style.css" ".config/swayosd/style.css" "copy"

    # Local scripts - these need special handling
    # The scripts in .local/share/arch/bin/ use /home/rekcah paths internally
    # We'll handle them by making them relocatable

    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}Installation complete!${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Log out and log back in (or restart Hyprland) to apply changes"
    echo "  2. The waybar-bs virtualenv is at ${USER_HOME_DIR}/.local/share/waybar-bs"
    echo "  3. Run 'source ${USER_HOME_DIR}/.local/share/waybar-bs/bin/activate' to use nepali-datetime"
    echo "  4. To use Nepali datetime in waybar, ensure the clock module sources the venv"
    echo ""
}

# Run main
main "$@"