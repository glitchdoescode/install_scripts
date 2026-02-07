#!/bin/bash
set -eo pipefail

# Google Antigravity Version Checker
# Helps you check if there's a newer version available

# --- Configuration ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKGBUILD_PATH="${SCRIPT_DIR}/PKGBUILD"
PKG_NAME="google-antigravity-bin"

# Google's Debian repository URLs
DEB_REPO_BASE="https://us-central1-apt.pkg.dev/projects/antigravity-auto-updater-dev/pool/antigravity-debian"
PACKAGES_URL="https://us-central1-apt.pkg.dev/projects/antigravity-auto-updater-dev/dists/antigravity-debian/main/binary-amd64/Packages"

# --- Colors ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

fetch_latest_version() {
    # Fetch the latest version from Google's repository
    local packages_content
    packages_content=$(curl -sL "$PACKAGES_URL" 2>/dev/null)

    if [ $? -ne 0 ]; then
        echo ""
        return
    fi

    # Extract all versions and find the highest one
    echo "$packages_content" | awk '
        /^Package: antigravity$/ { in_pkg=1 }
        in_pkg && /^Version:/ {
            version=$2
            # Store version for comparison
            versions[version] = version
        }
        in_pkg && /^$/ { in_pkg=0 }
        END {
            # Sort versions and print the highest
            max_ver = ""
            for (v in versions) {
                if (max_ver == "" || v > max_ver) {
                    max_ver = v
                }
            }
            print max_ver
        }
    '
}

main() {
    echo ""
    log "Google Antigravity Version Checker"
    echo ""

    # Get current versions
    INSTALLED_VERSION=$(get_installed_version)
    PKGBUILD_VERSION=$(get_pkgbuild_version)

    if [ -n "$INSTALLED_VERSION" ]; then
        log "Installed version: $INSTALLED_VERSION"
    else
        warn "Not installed"
    fi

    if [ -n "$PKGBUILD_VERSION" ]; then
        log "PKGBUILD version: $PKGBUILD_VERSION"
    else
        error "Could not read PKGBUILD version"
    fi

    echo ""
    log "Checking Google's repository for latest version..."

    # Fetch latest version from repository
    LATEST_VERSION=$(fetch_latest_version)

    if [ -n "$LATEST_VERSION" ]; then
        LATEST_PKGVER=$(echo "$LATEST_VERSION" | cut -d'-' -f1)
        LATEST_FULL="${LATEST_PKGVER}-1"

        echo -e "\033[0;36mLatest available version:\033[0m $LATEST_VERSION"
        echo ""

        if [ -n "$PKGBUILD_VERSION" ] && [ "$PKGBUILD_VERSION" != "$LATEST_FULL" ]; then
            warn "UPDATE AVAILABLE: $PKGBUILD_VERSION → $LATEST_FULL"
            echo ""
            echo "To automatically update and install:"
            echo "  $SCRIPT_DIR/auto_update.sh"
            echo ""
            echo "Or manually:"
            echo "1. Edit PKGBUILD at: $PKGBUILD_PATH"
            echo "2. Run: $SCRIPT_DIR/install.sh"
        elif [ -n "$PKGBUILD_VERSION" ]; then
            success "PKGBUILD is up-to-date with latest version!"
        fi

        if [ -n "$INSTALLED_VERSION" ] && [ "$INSTALLED_VERSION" != "$LATEST_FULL" ]; then
            warn "Your installed version ($INSTALLED_VERSION) is outdated"
            echo ""
            echo "Run: $SCRIPT_DIR/auto_update.sh"
        elif [ -n "$INSTALLED_VERSION" ]; then
            success "Your installation is up-to-date!"
        fi
    else
        warn "Could not fetch latest version from repository"
        echo ""
        echo "To manually check for updates:"
        echo "1. Visit: https://antigravity.google/"
        echo "2. Check the latest version number"
        echo "3. Run: $SCRIPT_DIR/auto_update.sh"
    fi

    echo ""

    if [ -n "$INSTALLED_VERSION" ] && [ -n "$PKGBUILD_VERSION" ]; then
        if [ "$INSTALLED_VERSION" == "$PKGBUILD_VERSION" ]; then
            success "Your installation matches the PKGBUILD version"
        else
            warn "Version mismatch - run install.sh to sync"
        fi
    fi
}

main "$@"
