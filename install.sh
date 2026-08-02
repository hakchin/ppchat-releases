#!/bin/sh
# ppchat CLI installer (Ppoppo Chat Console Client)
# Usage: curl -fsSL https://raw.githubusercontent.com/hakchin/ppoppo-releases/main/install.sh | sh
set -eu

# The distribution repo and the PPOPPO_* env namespace keep the platform name;
# only the shipped binary was renamed ppoppo -> ppchat in v0.6.10.
REPO="hakchin/ppoppo-releases"
BINARY="ppchat"
INSTALL_DIR="${PPOPPO_INSTALL_DIR:-/usr/local/bin}"

main() {
    detect_platform
    get_latest_version
    download_and_install
    verify_installation
}

detect_platform() {
    OS="$(uname -s)"
    ARCH="$(uname -m)"

    case "$OS" in
        Linux)  OS_TARGET="unknown-linux-gnu" ;;
        Darwin) OS_TARGET="apple-darwin" ;;
        MINGW*|MSYS*|CYGWIN*)
            echo "Error: Windows detected. Please download from:"
            echo "  https://github.com/${REPO}/releases/latest"
            exit 1
            ;;
        *)
            echo "Error: Unsupported OS: $OS"
            exit 1
            ;;
    esac

    case "$ARCH" in
        x86_64|amd64)  ARCH_TARGET="x86_64" ;;
        aarch64|arm64) ARCH_TARGET="aarch64" ;;
        *)
            echo "Error: Unsupported architecture: $ARCH"
            exit 1
            ;;
    esac

    TARGET="${ARCH_TARGET}-${OS_TARGET}"
    echo "Detected platform: ${TARGET}"
}

get_latest_version() {
    if command -v curl >/dev/null 2>&1; then
        VERSION=$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest" \
            | grep '"tag_name"' | head -1 | cut -d'"' -f4)
    elif command -v wget >/dev/null 2>&1; then
        VERSION=$(wget -qO- "https://api.github.com/repos/${REPO}/releases/latest" \
            | grep '"tag_name"' | head -1 | cut -d'"' -f4)
    else
        echo "Error: curl or wget is required"
        exit 1
    fi

    if [ -z "$VERSION" ]; then
        echo "Error: Could not determine latest version"
        echo "Check releases at: https://github.com/${REPO}/releases"
        exit 1
    fi

    echo "Latest version: ${VERSION}"
}

download_and_install() {
    ASSET_NAME="${BINARY}-${TARGET}.tar.gz"
    URL="https://github.com/${REPO}/releases/download/${VERSION}/${ASSET_NAME}"

    TMPDIR=$(mktemp -d)
    trap 'rm -rf "$TMPDIR"' EXIT

    echo "Downloading ${URL}..."
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$URL" -o "${TMPDIR}/${ASSET_NAME}"
    else
        wget -q "$URL" -O "${TMPDIR}/${ASSET_NAME}"
    fi

    echo "Extracting..."
    tar xzf "${TMPDIR}/${ASSET_NAME}" -C "$TMPDIR"

    echo "Installing to ${INSTALL_DIR}/${BINARY}..."
    if [ -w "$INSTALL_DIR" ]; then
        mv "${TMPDIR}/${BINARY}" "${INSTALL_DIR}/${BINARY}"
    else
        echo "Requires elevated permissions to install to ${INSTALL_DIR}"
        sudo mv "${TMPDIR}/${BINARY}" "${INSTALL_DIR}/${BINARY}"
    fi
    chmod +x "${INSTALL_DIR}/${BINARY}"
}

verify_installation() {
    if command -v "$BINARY" >/dev/null 2>&1; then
        echo ""
        echo "ppchat installed successfully!"
        echo "  Version: $($BINARY --version 2>/dev/null || echo "$VERSION")"
        echo "  Path:    $(command -v $BINARY)"
        echo ""
        echo "Get started:"
        echo "  ppchat auth import --help"
    else
        echo ""
        echo "ppchat installed to ${INSTALL_DIR}/${BINARY}"
        echo "Make sure ${INSTALL_DIR} is in your PATH."
    fi
}

main
