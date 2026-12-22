#!/usr/bin/env bash
# neojac installer
#
# Downloads a neojac release from GitHub Releases and puts it at
# ~/.local/bin/neojac. A release is that one file: its runtime, its toolchain
# and its documentation are inside it. What it writes out of itself as it works
# goes in its store, which it makes again whenever it is missing.
#
# Installed as the latest release, neojac follows the releases from then on: it
# fetches a newer one alongside a build and puts it in its own place (neojac
# update). Installed with --version, it stays at that release.
#
# Usage:
#   bash install.sh
#
# Options:
#   --version V   Install a specific release (e.g. 0.1.1), and stay at it
#   --uninstall   Remove neojac
#   --help        Print usage
#
# Environment:
#   NEOJAC_BIN_DIR  Where neojac goes (default ~/.local/bin)

set -euo pipefail

REPO="${RELEASES_REPO:-}"
RECORDS="${HOME}/.neojac"
BIN_DIR="${NEOJAC_BIN_DIR:-${HOME}/.local/bin}"

VERSION=""
STAYS=false
UNINSTALL=false

info() {
    printf "\033[0;34m[neojac]\033[0m %s\n" "$*"
}

warn() {
    printf "\033[0;33m[neojac]\033[0m %s\n" "$*" >&2
}

err() {
    printf "\033[0;31m[neojac]\033[0m %s\n" "$*" >&2
}

has_cmd() {
    command -v "$1" &>/dev/null
}

need_cmd() {
    if ! has_cmd "$1"; then
        err "Required command not found: $1"
        err "Please install '$1' and try again."
        exit 1
    fi
}

# Authenticated when GITHUB_TOKEN/GH_TOKEN is set: unauthenticated API calls
# share a per-IP rate limit that CI runners exhaust.
api_curl() {
    local token="${GITHUB_TOKEN:-${GH_TOKEN:-}}"
    if [[ -n "$token" ]]; then
        curl -fsSL -H "Authorization: Bearer ${token}" "$@"
    else
        curl -fsSL "$@"
    fi
}

usage() {
    cat <<EOF
neojac installer

Downloads a neojac release, one file, and puts it at ${BIN_DIR}/neojac.
The latest release follows the releases from then on (neojac update); one
installed with --version stays at it.

USAGE:
    bash install.sh [OPTIONS]
    NEOJAC_RELEASE_DIR=directory bash install.sh --version V

OPTIONS:
    --version V   Install a specific release (e.g. 0.1.1), and stay at it
    --uninstall   Remove neojac
    --help        Print this help message

ENVIRONMENT:
    NEOJAC_BIN_DIR  Where neojac goes (default ~/.local/bin)
    RELEASES_REPO   GitHub repository for downloads (default jaseci-labs/neojac)
EOF
}

detect_platform() {
    case "$(uname -s)" in
        Linux*) OS="linux" ;;
        Darwin*) OS="macos" ;;
        MINGW* | MSYS* | CYGWIN*)
            err "This installer is for Linux and macOS. Use the Windows download neojac-<version>-windows-x86_64-setup.exe or run this installer inside WSL2."
            exit 1
            ;;
        *)
            err "Unsupported operating system: $(uname -s)"
            exit 1
            ;;
    esac
    case "$(uname -m)" in
        x86_64 | amd64) ARCH="x86_64" ;;
        aarch64 | arm64) ARCH="aarch64" ;;
        *)
            err "Unsupported architecture: $(uname -m)"
            exit 1
            ;;
    esac
    if [[ "$OS" == "macos" && "$ARCH" == "x86_64" ]]; then
        err "neojac ships no Intel macOS build: its macOS release is arm64 (Apple"
        err "Silicon) code, which Intel hardware cannot run."
        exit 1
    fi
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --version)
                if [[ $# -lt 2 ]]; then
                    err "--version requires a version (e.g. --version 0.1.1)"
                    exit 1
                fi
                VERSION="${2#v}"
                STAYS=true
                shift 2
                ;;
            --uninstall)
                UNINSTALL=true
                shift
                ;;
            --help | -h)
                usage
                exit 0
                ;;
            *)
                err "Unknown option: $1"
                usage
                exit 1
                ;;
        esac
    done
}

latest_version() {
    local response tag
    response=$(api_curl "https://api.github.com/repos/${REPO}/releases/latest" 2>/dev/null) || {
        err "Failed to query GitHub for the latest release."
        err "Check your connection, or name a version with --version."
        exit 1
    }
    tag=$(echo "$response" | grep -o '"tag_name":[[:space:]]*"[^"]*"' | sed -n '1p' | sed -E 's/.*"v?([^"]*)"$/\1/')
    if [[ -z "$tag" ]]; then
        err "Could not determine the latest release; name one with --version."
        exit 1
    fi
    echo "$tag"
}

# Download the release archive at $1 to $2. It is hundreds of megabytes, so on
# a terminal curl draws its progress bar: on stderr, which is still the
# terminal when this script is piped to bash. Anywhere else (a CI log, a file)
# it prints only errors.
download_archive() {
    if [[ -t 2 ]]; then
        curl -fL --progress-bar -o "$2" "$1"
    else
        curl -fsSL -o "$2" "$1"
    fi
}

sha256_of() {
    if has_cmd sha256sum; then
        sha256sum "$1" | awk '{print $1}'
    elif has_cmd shasum; then
        shasum -a 256 "$1" | awk '{print $1}'
    else
        err "Neither sha256sum nor shasum is available to verify the download."
        exit 1
    fi
}

warn_path() {
    if echo "$PATH" | tr ':' '\n' | grep -qxF "$BIN_DIR"; then
        return 0
    fi
    local shell_name profile=""
    shell_name="$(basename "${SHELL:-/bin/bash}")"
    case "$shell_name" in
        zsh) profile="$HOME/.zshrc" ;;
        bash)
            if [[ -f "$HOME/.bashrc" ]]; then
                profile="$HOME/.bashrc"
            else
                profile="$HOME/.bash_profile"
            fi
            ;;
        fish) profile="$HOME/.config/fish/config.fish" ;;
    esac
    warn ""
    warn "${BIN_DIR} is not on your PATH. Add it:"
    if [[ "$shell_name" == "fish" ]]; then
        warn "  fish_add_path ${BIN_DIR}"
    elif [[ -n "$profile" ]]; then
        warn "  echo 'export PATH=\"${BIN_DIR}:\$PATH\"' >> ${profile}"
    else
        warn "  export PATH=\"${BIN_DIR}:\$PATH\""
    fi
    warn ""
}

# Compile and run a one-line program with the installed compiler, started as
# it will be from now on: by its name, found on PATH in the directory $1.
# Proof that it runs from there on what it carries. The run is
# the installer's, not the user's: it records nothing of its use, and leaves the
# notice about that to the user's own first run.
smoke_test() {
    local bin_dir="$1" work out
    work=$(mktemp -d)
    printf '%s\n' 'with entry { print("neojac is ready"); }' > "${work}/hello.jac"
    if PATH="${bin_dir}:${PATH}" NEOJAC_TELEMETRY=off neojac build "${work}/hello.jac" -o "${work}/hello" && out=$("${work}/hello") && [[ "$out" == "neojac is ready" ]]; then
        rm -rf "$work"
        return 0
    fi
    rm -rf "$work"
    return 1
}

# Say which neojac follows the releases: this one, installed as the latest, or
# none, when it was installed by its version. The runs are the installer's, as
# the test build is. A release from before neojac update has no such command
# and follows nothing, which is what --version asks of it.
follow_releases() {
    local bin_dir="$1"
    if $STAYS; then
        PATH="${bin_dir}:${PATH}" NEOJAC_TELEMETRY=off neojac update off > /dev/null 2>&1 || true
        info "It stays at ${VERSION}: neojac update takes the newest release, and neojac update on follows them."
    elif PATH="${bin_dir}:${PATH}" NEOJAC_TELEMETRY=off neojac update on > /dev/null; then
        info "It follows the releases: a newer one is fetched alongside a build and takes over as a command starts."
        info "  neojac docs update says how; neojac update off stops it."
    fi
}

install_release() {
    need_cmd gzip
    if [[ -n "${NEOJAC_RELEASE_DIR:-}" ]]; then
        if [[ -z "$VERSION" || -n "$REPO" ]]; then
            err "NEOJAC_RELEASE_DIR requires --version and cannot be combined with RELEASES_REPO."
            exit 1
        fi
    else
        REPO="${REPO:-jaseci-labs/neojac}"
        if [[ ! "$REPO" =~ ^[a-zA-Z0-9_.-]+/[a-zA-Z0-9_.-]+$ ]]; then
            err "Set RELEASES_REPO to the GitHub owner/repository providing this release."
            exit 1
        fi
        need_cmd curl
    fi

    if [[ -z "$VERSION" ]]; then
        info "Fetching the latest version..."
        VERSION=$(latest_version)
    fi
    if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        err "Expected a release version such as 0.7.1."
        exit 1
    fi
    local name="neojac-${VERSION}-${OS}-${ARCH}"
    local archives="${NEOJAC_RELEASE_DIR:-}"
    if [[ -z "$archives" ]]; then
        local url="https://github.com/${REPO}/releases/download/v${VERSION}/${name}.gz"
        tmpdir=$(mktemp -d)
        trap 'rm -rf "${tmpdir:-}"' EXIT
        archives="$tmpdir"
        info "Downloading ${name}..."
        download_archive "$url" "${archives}/${name}.gz"
        curl -fsSL -o "${archives}/${name}.gz.sha256" "${url}.sha256"
    fi
    local expected actual
    expected=$(awk '{print $1}' "${archives}/${name}.gz.sha256")
    actual=$(sha256_of "${archives}/${name}.gz")
    if [[ "$expected" != "$actual" ]]; then
        err "Checksum verification failed."
        err "  expected: ${expected}"
        err "  got:      ${actual}"
        exit 1
    fi
    info "Checksum verified."

    # Written beside where it goes and renamed there, so that a neojac that is
    # running is never a file half written.
    mkdir -p "$BIN_DIR"
    local fresh="${BIN_DIR}/.neojac.$$"
    if ! gzip -dc "${archives}/${name}.gz" > "$fresh"; then
        rm -f "$fresh"
        err "Failed to unpack ${name}.gz into ${BIN_DIR}"
        exit 1
    fi
    chmod 755 "$fresh"
    mv -f "$fresh" "${BIN_DIR}/neojac"

    # What a release that was an unpacked archive left there: each version's
    # directory, and the link to the current one. This neojac is the one file.
    rm -f "${RECORDS}/current"
    for old in "${RECORDS}"/*/bin/neojac; do
        if [[ -e "$old" ]]; then
            rm -rf "$(dirname "$(dirname "$old")")"
        fi
    done

    if smoke_test "$BIN_DIR"; then
        info "neojac ${VERSION} installed: ${BIN_DIR}/neojac"
        info "Try it:  neojac build hello.jac -o hello && ./hello"
        follow_releases "$BIN_DIR"
        info "neojac collects anonymous usage statistics: which commands run, the codes of the diagnostics they report, and neojac's version and platform."
        info "  Set NEOJAC_TELEMETRY=off to opt out. See neojac docs telemetry for details."
    else
        err "neojac ${VERSION} was put at ${BIN_DIR}/neojac, but it could not compile"
        err "and run a test program on this machine."
        exit 1
    fi
    warn_path
}

# Where neojac keeps what it writes out of itself, fetches and builds, which is
# its to make again: its store, in the cache directory of the system.
store_dir() {
    if [[ -n "${NEOJAC_STORE_DIR:-}" ]]; then
        echo "$NEOJAC_STORE_DIR"
    elif [[ "$(uname -s)" == Darwin* ]]; then
        echo "${HOME}/Library/Caches/neojac"
    else
        echo "${XDG_CACHE_HOME:-${HOME}/.cache}/neojac"
    fi
}

do_uninstall() {
    local removed=false store home
    home=$(store_dir)
    store="$home/artifacts-v3"
    if [[ -e "${BIN_DIR}/neojac" || -L "${BIN_DIR}/neojac" ]]; then
        info "Removing ${BIN_DIR}/neojac..."
        rm -f "${BIN_DIR}/neojac" "${BIN_DIR}/.neojac.next"
        removed=true
    fi
    # Of the store, what neojac keeps there and nothing else: a directory
    # NEOJAC_STORE_DIR names may hold other things, which are not neojac's.
    # (The layout is jac/artifacts/store's.)
    if [[ -d "$store" && ! -L "$store" && -f "$store/CACHEDIR.TAG" ]]; then
        info "Removing neojac's store in ${store}..."
        for kept in content verified actions holders projects kept runs carried names claims user; do
            if [[ -d "$store/$kept" ]]; then
                rm -rf "${store:?}/${kept:?}"
            fi
        done
        rm -f "$store/collect.lock" "$store/sweep.lock" "$store/next-sweep.lock" "$store/CACHEDIR.TAG"
        rmdir "$store" 2> /dev/null || true
        rmdir "$home" 2> /dev/null || true
        removed=true
    fi
    if [[ -d "$RECORDS" ]]; then
        info "Removing ${RECORDS}..."
        rm -rf "${RECORDS:?}"
        removed=true
    fi
    if $removed; then
        info "neojac has been uninstalled."
    else
        warn "No neojac installation found."
    fi
}

main() {
    parse_args "$@"
    if $UNINSTALL; then
        do_uninstall
        exit 0
    fi
    detect_platform
    info "Detected platform: ${OS}-${ARCH}"
    install_release
}

main "$@"
