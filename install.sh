#!/bin/sh
# ppchat CLI installer (Ppoppo Chat Console Client)
# Usage: curl -fsSL https://raw.githubusercontent.com/hakchin/ppchat-releases/main/install.sh | sh
#
# Environment:
#   PPOPPO_INSTALL_DIR   where to install       (default: /usr/local/bin)
#   PPOPPO_VERSION       install this tag       (default: latest release)
#                        also the escape hatch when the GitHub API rate-limits
set -eu

# The PPOPPO_* env namespace keeps the platform name -- it names on-disk state a
# user already has, so moving it would make an install into a migration. The
# distribution repo carries no such state and followed the binary:
# ppoppo-releases -> ppchat-releases (2026-08-12). GitHub redirects the old path
# for web, API, raw and release downloads, so pre-rename one-liners still work.
REPO="hakchin/ppchat-releases"
BINARY="ppchat"
LEGACY_BINARY="ppoppo"
INSTALL_DIR="${PPOPPO_INSTALL_DIR:-/usr/local/bin}"

main() {
    require_downloader
    detect_platform
    resolve_version
    download_and_install
    verify_installation
}

die() { echo "Error: $*" >&2; exit 1; }

require_downloader() {
    if command -v curl >/dev/null 2>&1; then DL=curl
    elif command -v wget >/dev/null 2>&1; then DL=wget
    else die "curl or wget is required"
    fi
}

# Writes the URL body to stdout. Note the explicit if/else: `cmd_a || cmd_b`
# would silently retry with the other tool on a genuine 404.
fetch() {
    if [ "$DL" = curl ]; then curl -fsSL "$1"; else wget -qO- "$1"; fi
}

detect_platform() {
    OS="$(uname -s)"
    ARCH="$(uname -m)"

    case "$OS" in
        Linux)  OS_TARGET="unknown-linux-gnu" ;;
        Darwin) OS_TARGET="apple-darwin" ;;
        MINGW*|MSYS*|CYGWIN*)
            die "Windows detected. Download manually from:
  https://github.com/${REPO}/releases/latest"
            ;;
        *) die "unsupported OS: $OS" ;;
    esac

    case "$ARCH" in
        x86_64|amd64)  ARCH_TARGET="x86_64" ;;
        aarch64|arm64) ARCH_TARGET="aarch64" ;;
        *) die "unsupported architecture: $ARCH" ;;
    esac

    TARGET="${ARCH_TARGET}-${OS_TARGET}"
    echo "Detected platform: ${TARGET}"
}

resolve_version() {
    if [ -n "${PPOPPO_VERSION:-}" ]; then
        VERSION="$PPOPPO_VERSION"
        echo "Requested version: ${VERSION}"
        return
    fi

    VERSION=$(fetch "https://api.github.com/repos/${REPO}/releases/latest" \
        | grep '"tag_name"' | head -1 | cut -d'"' -f4) || true

    [ -n "$VERSION" ] || die "could not determine the latest version.
  The GitHub API rate-limits unauthenticated requests (60/hour per IP).
  Pick a tag from https://github.com/${REPO}/releases and pin it:
    curl -fsSL <installer-url> | PPOPPO_VERSION=v0.0.0 sh"

    echo "Latest version: ${VERSION}"
}

download_and_install() {
    ASSET_NAME="${BINARY}-${TARGET}.tar.gz"
    URL="https://github.com/${REPO}/releases/download/${VERSION}/${ASSET_NAME}"

    # Not named TMPDIR: that is a special variable mktemp and others consult.
    WORK=$(mktemp -d)
    trap 'rm -rf "$WORK"' EXIT

    echo "Downloading ${URL}..."
    fetch "$URL" > "${WORK}/${ASSET_NAME}" || die "download failed.
  Check that ${VERSION} exists and ships ${ASSET_NAME}:
    https://github.com/${REPO}/releases/tag/${VERSION}
  Releases before v0.6.10 ship '${LEGACY_BINARY}-<triple>.tar.gz' instead --
  this installer only installs ${BINARY}."

    echo "Extracting..."
    tar xzf "${WORK}/${ASSET_NAME}" -C "$WORK" || die "downloaded file is not a valid .tar.gz"

    # Fail here with the archive contents rather than letting `mv` fail opaquely.
    [ -f "${WORK}/${BINARY}" ] || die "archive did not contain '${BINARY}'.
  Contents: $(ls -A "$WORK" | tr '\n' ' ')"

    # chmod before the move: after `sudo mv` into a root-owned directory a
    # non-root chmod is not guaranteed to succeed.
    chmod +x "${WORK}/${BINARY}"

    echo "Installing to ${INSTALL_DIR}/${BINARY}..."
    [ -d "$INSTALL_DIR" ] || mkdir -p "$INSTALL_DIR" 2>/dev/null || true
    if [ -w "$INSTALL_DIR" ]; then
        mv "${WORK}/${BINARY}" "${INSTALL_DIR}/${BINARY}"
    else
        echo "Requires elevated permissions to install to ${INSTALL_DIR}"
        sudo mkdir -p "$INSTALL_DIR"
        sudo mv "${WORK}/${BINARY}" "${INSTALL_DIR}/${BINARY}"
    fi
}

verify_installation() {
    DEST="${INSTALL_DIR}/${BINARY}"
    [ -x "$DEST" ] || die "installation failed: ${DEST} is missing or not executable"

    # Verify the file we just wrote -- NOT `command -v`, which searches PATH and
    # will happily report a different, older copy as if it were this install.
    INSTALLED=$("$DEST" --version 2>/dev/null || echo "$VERSION")

    echo ""
    echo "ppchat installed successfully!"
    echo "  Version: ${INSTALLED}"
    echo "  Path:    ${DEST}"

    RESOLVED=$(command -v "$BINARY" 2>/dev/null || true)
    if [ -z "$RESOLVED" ]; then
        echo ""
        echo "Warning: ${INSTALL_DIR} is not in your PATH -- '${BINARY}' will not run yet."
        echo "  Add it to your shell profile:"
        echo "    export PATH=\"${INSTALL_DIR}:\$PATH\""
    elif [ "$RESOLVED" != "$DEST" ]; then
        echo ""
        echo "Warning: another '${BINARY}' comes first in your PATH and shadows this install."
        echo "  shadowing: ${RESOLVED} ($("$RESOLVED" --version 2>/dev/null || echo 'unknown version'))"
        echo "  installed: ${DEST} (${INSTALLED})"
        echo "  Remove the other copy, or put ${INSTALL_DIR} earlier in PATH."
    fi

    # v0.6.10 renamed the binary and deliberately leaves the old one in place.
    # Only fires for users upgrading across that rename.
    LEGACY=$(command -v "$LEGACY_BINARY" 2>/dev/null || true)
    if [ -n "$LEGACY" ]; then
        echo ""
        echo "Note: the pre-v0.6.10 binary is still installed at ${LEGACY}."
        echo "  It is a separate, older program -- your config and session are shared"
        echo "  and unaffected. Remove it once you have migrated:"
        echo "    rm -f \"${LEGACY}\""
    fi

    echo ""
    echo "Get started:"
    echo "  ${BINARY} auth import --help"
}

main
