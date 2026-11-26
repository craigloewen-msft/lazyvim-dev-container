#!/bin/sh
# Installs a complete LazyVim environment for the dev container's remote user.
set -eu

NEOVIM_VERSION="${NEOVIMVERSION:-latest}"
STARTER_REF="${STARTERREF:-main}"
INSTALL_TOOLS="${INSTALLTOOLS:-true}"
PRELOAD_PLUGINS="${PRELOADPLUGINS:-true}"
NODE_MAJOR="${NODEVERSION:-22}"
NPM_REGISTRY="${NPMREGISTRY:-https://packagefeedproxy.microsoft.io/npm/}"
STARTER_REPOSITORY="https://github.com/LazyVim/starter.git"
USERNAME="${_REMOTE_USER:-${_CONTAINER_USER:-root}}"

log() { echo "lazyvim: $*"; }
fail() { echo "lazyvim: error: $*" >&2; exit 1; }

is_true() {
    case "$1" in
        true|TRUE|True|1|yes|YES) return 0 ;;
        *) return 1 ;;
    esac
}

install_packages() {
    if command -v apt-get >/dev/null 2>&1; then
        apt-get update -y
        DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$@"
        rm -rf /var/lib/apt/lists/*
    elif command -v apk >/dev/null 2>&1; then
        apk add --no-cache "$@"
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y "$@"
    elif command -v microdnf >/dev/null 2>&1; then
        microdnf install -y "$@"
    elif command -v yum >/dev/null 2>&1; then
        yum install -y "$@"
    else
        fail "no supported package manager is available"
    fi
}

is_musl() {
    ls /lib/ld-musl-* >/dev/null 2>&1
}

architecture() {
    case "$(uname -m)" in
        x86_64|amd64)
            printf '%s\n' x86_64
            ;;
        aarch64|arm64)
            printf '%s\n' arm64
            ;;
        *)
            fail "unsupported architecture: $(uname -m)"
            ;;
    esac
}

node_major() {
    node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0
}

install_node() {
    if is_musl; then
        install_packages nodejs npm
        return
    fi

    arch="$(architecture)"
    node_arch=x64
    [ "$arch" = arm64 ] && node_arch=arm64
    base="https://nodejs.org/dist/latest-v${NODE_MAJOR}.x"
    sums="$(curl -fsSL "$base/SHASUMS256.txt")" ||
        fail "cannot download Node.js checksums from $base"
    line="$(printf '%s\n' "$sums" |
        grep " node-v[0-9.]*-linux-${node_arch}.tar.gz$")" ||
        fail "cannot find the Node.js linux-${node_arch} release in $base"
    file="${line##* }"
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT HUP INT TERM
    curl -fsSL "$base/$file" -o "$tmp/$file"
    (cd "$tmp" && printf '%s\n' "$line" | sha256sum -c - >/dev/null) ||
        fail "Node.js checksum verification failed"
    tar -xzf "$tmp/$file" -C /usr/local --strip-components=1 --no-same-owner \
        --exclude CHANGELOG.md --exclude LICENSE --exclude README.md
    rm -rf "$tmp"
    trap - EXIT HUP INT TERM
}

install_neovim() {
    if is_musl; then
        log "installing the distribution Neovim package (musl)"
        install_packages neovim
        return
    fi

    arch="$(architecture)"
    case "$NEOVIM_VERSION" in
        latest)
            url="https://github.com/neovim/neovim/releases/latest/download/nvim-linux-${arch}.tar.gz"
            ;;
        stable|nightly)
            url="https://github.com/neovim/neovim/releases/download/${NEOVIM_VERSION}/nvim-linux-${arch}.tar.gz"
            ;;
        v*)
            url="https://github.com/neovim/neovim/releases/download/${NEOVIM_VERSION}/nvim-linux-${arch}.tar.gz"
            ;;
        *)
            url="https://github.com/neovim/neovim/releases/download/v${NEOVIM_VERSION}/nvim-linux-${arch}.tar.gz"
            ;;
    esac

    log "installing Neovim $NEOVIM_VERSION for $arch"
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT HUP INT TERM
    curl -fsSL "$url" -o "$tmp/nvim.tar.gz" ||
        fail "cannot download Neovim from $url"
    tar -xzf "$tmp/nvim.tar.gz" -C "$tmp"
    rm -rf /opt/neovim
    mv "$tmp/nvim-linux-$arch" /opt/neovim
    ln -sf /opt/neovim/bin/nvim /usr/local/bin/nvim
    rm -rf "$tmp"
    trap - EXIT HUP INT TERM
}

install_lazygit() {
    command -v lazygit >/dev/null 2>&1 && return
    arch="$(architecture)"
    lazygit_arch=x86_64
    [ "$arch" = arm64 ] && lazygit_arch=arm64
    log "installing lazygit"
    metadata="$(curl -fsSL https://api.github.com/repos/jesseduffield/lazygit/releases/latest)" ||
        fail "cannot resolve the latest lazygit release"
    asset="$(printf '%s\n' "$metadata" |
        grep "browser_download_url.*lazygit_.*_linux_${lazygit_arch}\\.tar\\.gz" |
        sed 's/^.*"browser_download_url": "//; s/".*$//' |
        head -n 1)"
    [ -n "$asset" ] || fail "cannot find a lazygit release for $lazygit_arch"
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT HUP INT TERM
    curl -fsSL "$asset" -o "$tmp/lazygit.tar.gz"
    tar -xzf "$tmp/lazygit.tar.gz" -C "$tmp"
    install -m 0755 "$tmp/lazygit" /usr/local/bin/lazygit
    rm -rf "$tmp"
    trap - EXIT HUP INT TERM
}

install_tools() {
    log "installing LazyVim development tools"
    if command -v apt-get >/dev/null 2>&1; then
        install_packages \
            build-essential ca-certificates cmake curl fd-find fzf git gzip \
            python3 python3-pip ripgrep tar unzip
        if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
            ln -sf "$(command -v fdfind)" /usr/local/bin/fd
        fi
    elif command -v apk >/dev/null 2>&1; then
        install_packages \
            build-base ca-certificates cmake curl fd fzf git gzip python3 py3-pip \
            ripgrep tar unzip
    else
        install_packages \
            ca-certificates cmake curl fd-find fzf gcc gcc-c++ git gzip make \
            python3 python3-pip ripgrep tar unzip
        if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
            ln -sf "$(command -v fdfind)" /usr/local/bin/fd
        fi
    fi

    if ! command -v node >/dev/null 2>&1 || [ "$(node_major)" -lt 18 ]; then
        install_node
    fi
    [ "$(node_major)" -ge 18 ] ||
        fail "Node.js 18 or newer is required, but $(node --version) is installed"

    npm config set registry "$NPM_REGISTRY" --location=global
    log "installing the tree-sitter CLI from $NPM_REGISTRY"
    npm install -g tree-sitter-cli
    npm cache clean --force >/dev/null 2>&1 || true
    install_lazygit
}

verify_versions() {
    nvim --version | head -n 1
    nvim --version | grep -q "NVIM v" || fail "Neovim is not executable"
    nvim --headless '+lua if vim.version().minor < 11 or (vim.version().minor == 11 and vim.version().patch < 2) then print("LazyVim requires Neovim 0.11.2 or newer"); vim.cmd("cquit 1") end' +qa ||
        fail "Neovim is older than 0.11.2"
}

command -v curl >/dev/null 2>&1 || install_packages ca-certificates curl
command -v tar >/dev/null 2>&1 || install_packages tar gzip
command -v git >/dev/null 2>&1 || install_packages git

if is_true "$INSTALL_TOOLS"; then
    install_tools
fi

install_neovim
verify_versions

user_entry="$(getent passwd "$USERNAME" 2>/dev/null || awk -F: -v user="$USERNAME" '$1 == user' /etc/passwd)"
[ -n "$user_entry" ] || fail "remote user '$USERNAME' does not exist"
USER_HOME="$(printf '%s\n' "$user_entry" | cut -d: -f6)"
USER_GROUP="$(id -gn "$USERNAME")"
[ -n "$USER_HOME" ] || fail "cannot determine the home directory for '$USERNAME'"

CONFIG_DIR="$USER_HOME/.config/nvim"
if [ ! -e "$CONFIG_DIR" ]; then
    install -d -o "$USERNAME" -g "$USER_GROUP" "$USER_HOME/.config"
    log "installing the LazyVim starter at $CONFIG_DIR"
    git clone --depth 1 --branch "$STARTER_REF" "$STARTER_REPOSITORY" "$CONFIG_DIR"
    rm -rf "$CONFIG_DIR/.git"
    chown -R "$USERNAME:$USER_GROUP" "$CONFIG_DIR"
else
    log "preserving existing Neovim configuration at $CONFIG_DIR"
fi

if is_true "$PRELOAD_PLUGINS"; then
    log "pre-downloading LazyVim plugins"
    install -d -o "$USERNAME" -g "$USER_GROUP" \
        "$USER_HOME/.local/share" "$USER_HOME/.local/state" "$USER_HOME/.cache"
    if command -v runuser >/dev/null 2>&1; then
        runuser -u "$USERNAME" -- env HOME="$USER_HOME" \
            nvim --headless "+Lazy! sync" +qa
    else
        su -s /bin/sh "$USERNAME" -c \
            "HOME='$USER_HOME' nvim --headless '+Lazy! sync' +qa"
    fi
fi

log "LazyVim is ready for $USERNAME"

