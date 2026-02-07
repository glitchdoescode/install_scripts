#!/bin/bash
set -eo pipefail

# Google Antigravity Auto-Updater for Arch Linux
# Automatically fetches the latest version and updates PKGBUILD

# --- Configuration ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKGBUILD_PATH="${SCRIPT_DIR}/PKGBUILD"
PKG_NAME="google-antigravity-bin"
REPO_URL="https://us-central1-apt.pkg.dev/projects/antigravity-auto-updater-dev"
PACKAGES_URL="${REPO_URL}/dists/antigravity-debian/main/binary-amd64/Packages"

# --- Colors ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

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

get_installed_version() {
    if pacman -Q "$PKG_NAME" &>/dev/null; then
        pacman -Q "$PKG_NAME" | awk '{print $2}'
    else
        echo ""
    fi
}

get_pkgbuild_version() {
    if [ ! -f "$PKGBUILD_PATH" ]; then
        echo ""
        return
    fi
    (
        source "$PKGBUILD_PATH"
        if [ -z "${pkgver:-}" ] || [ -z "${pkgrel:-}" ]; then
            echo ""
            return
        fi
        echo "${pkgver}-${pkgrel}"
    )
}

fetch_latest_version_info() {
    log "Fetching latest version from Google's repository..."

    # Download the Packages index
    local packages_content
    packages_content=$(curl -sL "$PACKAGES_URL" 2>&1)

    if [ $? -ne 0 ]; then
        error_exit "Failed to fetch package information from repository"
    fi

    # Find the highest version number
    local all_entries
    all_entries=$(echo "$packages_content" | awk '
        /^Package: antigravity$/ { in_pkg=1; entry="" }
        in_pkg { entry=entry $0 "\n" }
        in_pkg && /^$/ {
            if (entry != "") {
                print entry "---ENTRY-SEPARATOR---"
            }
            in_pkg=0
            entry=""
        }
    ')

    # Find the entry with the highest version
    local latest_entry
    latest_entry=$(echo "$all_entries" | awk -F'---ENTRY-SEPARATOR---' '
        {
            for (i=1; i<=NF; i++) {
                entry = $i
                if (match(entry, /Version: ([^\n]+)/, ver)) {
                    version = ver[1]
                    if (max_version == "" || version > max_version) {
                        max_version = version
                        max_entry = entry
                    }
                }
            }
        }
        END { print max_entry }
    ')

    if [ -z "$latest_entry" ]; then
        error_exit "Could not parse version information from repository"
    fi

    # Extract details
    LATEST_VERSION=$(echo "$latest_entry" | grep "^Version:" | awk '{print $2}')
    LATEST_FILENAME=$(echo "$latest_entry" | grep "^Filename:" | awk '{print $2}')
    LATEST_SHA256=$(echo "$latest_entry" | grep "^SHA256:" | awk '{print $2}')

    # Extract version components
    LATEST_PKGVER=$(echo "$LATEST_VERSION" | cut -d'-' -f1)

    # Extract build number and hash from filename
    LATEST_BUILD=$(echo "$LATEST_FILENAME" | sed -n 's/.*antigravity_[0-9.]*-\([0-9]*\)_amd64.*/\1/p')
    LATEST_HASH=$(echo "$LATEST_FILENAME" | sed -n 's/.*amd64_\([a-f0-9]*\)\.deb/\1/p')

    if [ -z "$LATEST_PKGVER" ] || [ -z "$LATEST_BUILD" ] || [ -z "$LATEST_HASH" ] || [ -z "$LATEST_SHA256" ]; then
        error_exit "Failed to parse version details"
    fi

    echo -e "${CYAN}Latest available version:${NC} $LATEST_VERSION"
    log "Package: $LATEST_FILENAME"
    log "SHA256: $LATEST_SHA256"
}

update_pkgbuild() {
    log "Updating PKGBUILD..."

    # Backup current PKGBUILD
    cp "$PKGBUILD_PATH" "${PKGBUILD_PATH}.backup"
    log "Backed up current PKGBUILD to ${PKGBUILD_PATH}.backup"

    # Read current PKGBUILD
    local current_content
    current_content=$(cat "$PKGBUILD_PATH")

    # Update pkgver
    current_content=$(echo "$current_content" | sed "s/^pkgver=.*/pkgver=${LATEST_PKGVER}/")

    # Update source URL (need to update the full .deb filename)
    local new_source="source=(
    \"https://us-central1-apt.pkg.dev/projects/antigravity-auto-updater-dev/pool/antigravity-debian/antigravity_\${pkgver}-${LATEST_BUILD}_amd64_${LATEST_HASH}.deb\"
)"
    current_content=$(echo "$current_content" | awk -v new_src="$new_source" '
        /^source=\(/ { in_source=1; print new_src; next }
        in_source && /^\)/ { in_source=0; next }
        !in_source { print }
    ')

    # Update SHA256
    current_content=$(echo "$current_content" | sed "s/^sha256sums=.*/sha256sums=('${LATEST_SHA256}')/")

    # Write updated PKGBUILD
    echo "$current_content" > "$PKGBUILD_PATH"

    success "PKGBUILD updated to version ${LATEST_PKGVER}"
}

main() {
    echo ""
    log "Google Antigravity Auto-Updater"
    echo ""

    # Check if PKGBUILD exists
    if [ ! -f "$PKGBUILD_PATH" ]; then
        error_exit "PKGBUILD not found at $PKGBUILD_PATH"
    fi

    # Get current versions
    INSTALLED_VERSION=$(get_installed_version)
    PKGBUILD_VERSION=$(get_pkgbuild_version)

    if [ -n "$INSTALLED_VERSION" ]; then
        log "Installed version: $INSTALLED_VERSION"
    else
        warn "Not installed"
    fi

    if [ -n "$PKGBUILD_VERSION" ]; then
        log "Current PKGBUILD version: $PKGBUILD_VERSION"
    fi

    echo ""

    # Fetch latest version
    fetch_latest_version_info

    echo ""

    # Compare versions
    LATEST_FULL="${LATEST_PKGVER}-1"

    if [ "$PKGBUILD_VERSION" == "$LATEST_FULL" ]; then
        success "PKGBUILD is already up-to-date!"

        if [ -n "$INSTALLED_VERSION" ] && [ "$INSTALLED_VERSION" != "$PKGBUILD_VERSION" ]; then
            echo ""
            warn "Your installed version ($INSTALLED_VERSION) differs from PKGBUILD"
            echo ""
            read -p "Install the PKGBUILD version? (y/N): " -n 1 -r
            echo ""
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                exec "${SCRIPT_DIR}/install.sh"
            fi
        fi
        exit 0
    fi

    warn "PKGBUILD needs update: $PKGBUILD_VERSION → $LATEST_FULL"
    echo ""

    # Ask for confirmation
    if [ "${1:-}" != "--yes" ] && [ "${1:-}" != "-y" ]; then
        read -p "Update PKGBUILD and install? (Y/n): " -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Nn]$ ]]; then
            log "Update cancelled"
            exit 0
        fi
    fi

    # Update PKGBUILD
    update_pkgbuild

    echo ""
    read -p "Install the updated version now? (Y/n): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Nn]$ ]]; then
        exec "${SCRIPT_DIR}/install.sh"
    else
        log "PKGBUILD updated. Run ./install.sh when ready to install."
    fi

    # Clean up backup file on success
    rm -f "${PKGBUILD_PATH}.backup"
}

main "$@"
