#!/bin/bash
#
# Fetch the LinWinTools toolset into $HOME/goepserver.
#
# LinWinTools stores its binaries in Git LFS, so a plain `git clone` only
# retrieves ~130-byte pointer files. This script makes sure Git LFS is set up
# and the real binaries are pulled and verified before copying them into place.
set -euo pipefail

REPO_URL="${LINWINTOOLS_REPO:-https://github.com/jameel3reef/LinWinTools}"
DEST="$HOME/goepserver"

mkdir -p "$DEST"

# --- Prerequisites -----------------------------------------------------------
if ! command -v git >/dev/null 2>&1; then
    echo "✗ git is required but not installed. Install git and retry." >&2
    exit 1
fi

if ! command -v git-lfs >/dev/null 2>&1; then
    echo "git-lfs not found; attempting to install it..."
    if command -v apt-get >/dev/null 2>&1; then
        sudo apt-get update -qq && sudo apt-get install -y git-lfs
    else
        echo "✗ git-lfs is required but not installed, and no supported package" >&2
        echo "  manager was found. Install git-lfs (https://git-lfs.com) and retry." >&2
        exit 1
    fi
fi

# Register the LFS smudge/clean filters for this user (idempotent)
git lfs install

# --- Clone into a fresh temporary directory ----------------------------------
TMP_DIR="$(mktemp -d /tmp/LinWinTools.XXXXXX)"
# Always clean up the temp clone, even on error
trap 'rm -rf "$TMP_DIR"' EXIT

echo "Cloning LinWinTools from $REPO_URL ..."
git clone "$REPO_URL" "$TMP_DIR"

# Explicitly fetch LFS objects in case the smudge filter was not active
echo "Fetching Git LFS objects (real tool binaries)..."
git -C "$TMP_DIR" lfs pull

# --- Sanity check: make sure we got real binaries, not LFS pointers ----------
SAMPLE="$TMP_DIR/windows/attacking/Rubeus.exe"
if [ -f "$SAMPLE" ]; then
    if head -c 64 "$SAMPLE" | grep -q 'git-lfs.github.com/spec'; then
        echo "✗ LFS objects were not materialised (still pointer files)." >&2
        echo "  Check network access and that git-lfs is working, then retry." >&2
        exit 1
    fi
fi

# --- Copy tools into place ---------------------------------------------------
for sub in windows/attacking windows/enumeration linux/attacking linux/enumeration; do
    echo "Installing $sub ..."
    mkdir -p "$DEST/$sub"
    if [ -d "$TMP_DIR/$sub" ]; then
        # -r handles any nested files; errors here are real and must surface
        cp -rf "$TMP_DIR/$sub/." "$DEST/$sub/"
    fi
done

echo "LinWinTools successfully integrated into goepserver ($DEST)!"
