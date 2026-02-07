#!/bin/bash
set -eo pipefail

# Google Antigravity Installer for Arch Linux
# This script installs/updates Google Antigravity using a local PKGBUILD

# --- Configuration ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKGBUILD_PATH="${SCRIPT_DIR}/PKGBUILD"
PKG_NAME="google-antigravity-bin"

# --- Colors for output ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# --- Helper Functions ---
log() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

error_exit() {
    error "$1"
    exit 1
}

check_command() {
    command -v "$1" >/dev/null 2>&1 || error_exit "Required command '$1' not found. Please install it."
}

get_installed_version() {
    if pacman -Q "$PKG_NAME" &>/dev/null; then
        pacman -Q "$PKG_NAME" | awk '{print $2}'
    else
        echo ""
    fi
}

get_pkgbuild_version() {
    if [ ! -f "$PKGBUILD_PATH" ]; then
        error_exit "PKGBUILD not found at $PKGBUILD_PATH"
    fi
    (
        source "$PKGBUILD_PATH"
        if [ -z "${pkgver:-}" ] || [ -z "${pkgrel:-}" ]; then
            error_exit "pkgver or pkgrel not defined in PKGBUILD"
        fi
        echo "${pkgver}-${pkgrel}"
    )
}

show_pkgbuild() {
    echo ""
    echo "=== PKGBUILD Contents ==="
    cat "$PKGBUILD_PATH"
    echo "========================"
    echo ""
}

# --- Main Script ---
main() {
    log "Google Antigravity Installer"
    echo ""

    # Check requirements
    check_command "makepkg"
    check_command "pacman"

    # Check if PKGBUILD exists
    if [ ! -f "$PKGBUILD_PATH" ]; then
        error_exit "PKGBUILD not found at $PKGBUILD_PATH"
    fi

    # Get versions
    INSTALLED_VERSION=$(get_installed_version)
    PKGBUILD_VERSION=$(get_pkgbuild_version)

    log "PKGBUILD version: $PKGBUILD_VERSION"

    if [ -n "$INSTALLED_VERSION" ]; then
        log "Installed version: $INSTALLED_VERSION"

        if [ "$INSTALLED_VERSION" == "$PKGBUILD_VERSION" ]; then
            success "Already up-to-date!"
            echo ""
            read -p "Reinstall anyway? (y/N): " -n 1 -r
            echo ""
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                log "Exiting."
                exit 0
            fi
        else
            warn "Version mismatch detected"
            log "Will update from $INSTALLED_VERSION to $PKGBUILD_VERSION"
            echo ""
        fi
    else
        log "$PKG_NAME is not installed"
        log "Will install version $PKGBUILD_VERSION"
        echo ""
    fi

    # Show PKGBUILD for review
    read -p "Review PKGBUILD before building? (y/N): " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        show_pkgbuild
        read -p "Proceed with installation? (Y/n): " -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Nn]$ ]]; then
            log "Installation cancelled."
            exit 0
        fi
    fi

    # Change to PKGBUILD directory
    cd "$SCRIPT_DIR"

    # Clean previous build artifacts
    log "Cleaning previous build artifacts..."
    rm -rf pkg src *.pkg.tar.zst *.deb *.tar.xz

    # Build and install
    log "Building package..."
    echo ""

    if makepkg -si --needed; then
        echo ""
        success "Installation completed successfully!"
        log "You can now run: antigravity"
    else
        echo ""
        error_exit "Installation failed"
    fi

    # Clean up all build artifacts (debs, built packages, intermediate dirs)
    log "Cleaning up build artifacts..."
    rm -rf pkg src *.pkg.tar.zst *.deb *.tar.xz
}

main "$@"
