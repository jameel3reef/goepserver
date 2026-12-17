#!/bin/bash
#
# GoEPServer installer: builds the server, installs it to /usr/bin, and
# fetches the LinWinTools toolset into $HOME/goepserver.
#
# Run as a normal user (NOT with sudo); it will prompt for sudo only for the
# single step that copies the binary into /usr/bin.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

mkdir -p "$HOME/goepserver"

# --- 1. Build the server -----------------------------------------------------
echo "==> Building GoEPServer..."
chmod +x ./build.sh
./build.sh   # exits non-zero on failure, so set -e stops the install here

# Work out the binary name build.sh just produced (mirrors its naming logic)
OS="$(uname -s | tr '[:upper:]' '[:lower:]')"
ARCH="$(uname -m)"
case "$ARCH" in
    x86_64) ARCH="amd64" ;;
    arm64|aarch64) ARCH="arm64" ;;
    armv7*) ARCH="arm" ;;
    i386|i686) ARCH="386" ;;
esac
case "$OS" in
    darwin) OS_NAME="macos" ;;
    *) OS_NAME="$OS" ;;
esac
if [ "$OS" = "windows" ]; then
    BINARY="goepserver-$OS_NAME-$ARCH.exe"
else
    BINARY="goepserver-$OS_NAME-$ARCH"
fi

if [ ! -f "$BINARY" ]; then
    echo "✗ Expected build output '$BINARY' was not produced. Aborting."
    exit 1
fi

# --- 2. Install the server ---------------------------------------------------
echo "==> Installing $BINARY to /usr/bin/goepserver (sudo required)..."
sudo cp "$BINARY" /usr/bin/goepserver
sudo chmod +x /usr/bin/goepserver

# --- 3. Install the tools ----------------------------------------------------
echo "==> Installing LinWinTools toolset..."
chmod +x ./tools.sh
./tools.sh

echo ""
echo "GoEPServer installed successfully!"
echo "You can now run GoEPServer using the command: goepserver"
echo "Tools are available in $HOME/goepserver"
