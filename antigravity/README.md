# Google Antigravity Installer for Arch Linux

This directory contains scripts to install and manage Google Antigravity on Arch Linux.

## What is Google Antigravity?

Google Antigravity is an agentic development platform from Google. This installer repackages the official `.deb` distribution for Arch Linux compatibility.

## Files

- `PKGBUILD` - Arch Linux package build script (our own implementation)
- `install.sh` - Main installer script (handles install/update)
- `check_updates.sh` - Check for updates from Google's repository
- `auto_update.sh` - **NEW!** Automatically fetch and install latest version
- `README.md` - This file

## Usage

### First Time Installation

```bash
cd /home/glitch/install_scripts/antigravity
./install.sh
```

The script will:
1. Show you the current PKGBUILD version
2. Ask if you want to review the PKGBUILD
3. Build the package using makepkg
4. Install it using pacman (will ask for sudo password)

### Updating

**Automatic Update (Recommended):**

```bash
./auto_update.sh
```

This will:
- Automatically fetch the latest version from Google's repository
- Update the PKGBUILD with new version, URL, and checksums
- Prompt you to install the update

**Manual Update:**

```bash
./install.sh
```

The script will:
- Detect if you have an older version
- Build and install the new version (from current PKGBUILD)

### Checking for Updates

```bash
./check_updates.sh
```

This will show you:
- Your currently installed version
- The PKGBUILD version
- **The latest version available from Google's repository**
- Whether an update is available

For automatic updates, use:
```bash
./auto_update.sh
```

## How to Update to a New Version

### Automatic (Recommended)

When Google releases a new version, simply run:

```bash
./auto_update.sh
```

This will:
1. Automatically fetch the latest version from Google's repository
2. Update the PKGBUILD with the correct version, URL, and SHA256
3. Prompt you to install the update

You can also run with `-y` flag to skip confirmation:
```bash
./auto_update.sh -y
```

### Manual Method

If you prefer manual updates:

1. Visit https://antigravity.google/ to find the latest version number

2. Edit the `PKGBUILD` file and update:
   - `pkgver=` (e.g., `1.15.8`)
   - `source=()` URL with the new .deb package URL
   - `sha256sums=()` with the new checksum

3. To get the new SHA256 checksum:
   ```bash
   # Download the .deb file first
   wget <new_deb_url>
   # Calculate checksum
   sha256sum antigravity_*.deb
   ```

4. Run `./install.sh` to build and install

## Security

This implementation:
- ✅ Uses Google's official `.deb` packages as source
- ✅ All files are in this directory (you control them)
- ✅ PKGBUILD is readable and inspectable
- ✅ No third-party repositories involved
- ✅ SHA256 checksums verify package integrity

## Dependencies

The following packages will be installed as dependencies:
- alsa-lib, dbus, gnupg, libnotify, libsecret
- libxkbfile, libxss, nss, gtk3, xdg-utils
- ripgrep, fd

## Running Antigravity

After installation, launch with:

```bash
antigravity
```

Or:

```bash
google-antigravity
```

## Troubleshooting

**Build fails:**
- Make sure you have `base-devel` installed: `sudo pacman -S base-devel`
- Check that all dependencies are available

**Permission denied:**
- The install step requires sudo for pacman

**Package not found:**
- Verify the download URL in PKGBUILD is still valid
- Check Google's website for the correct package URL

## Uninstall

```bash
sudo pacman -R google-antigravity-bin
```

## Source

This is an independent implementation. The original Google Antigravity is from:
- https://antigravity.google/

The official `.deb` packages are downloaded from Google's repository:
- https://us-central1-apt.pkg.dev/projects/antigravity-auto-updater-dev/
