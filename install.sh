#!/usr/bin/env bash
set -euo pipefail

enable_colors() {
    # prefer terminal safe colored and bold text when tput is supported
    if tput setaf 0 &>/dev/null; then
        ALL_OFF="$(tput sgr0)"
        BOLD="$(tput bold)"
        RED="${BOLD}$(tput setaf 1)"
        GREEN="${BOLD}$(tput setaf 2)"
        YELLOW="${BOLD}$(tput setaf 3)"
        BLUE="${BOLD}$(tput setaf 4)"
    else
        ALL_OFF="\e[0m"
        BOLD="\e[1m"
        RED="${BOLD}\e[31m"
        GREEN="${BOLD}\e[32m"
        YELLOW="${BOLD}\e[33m"
        BLUE="${BOLD}\e[34m"
    fi
    # shellcheck disable=SC2034
    readonly ALL_OFF BOLD BLUE GREEN RED YELLOW
}
enable_colors

msg() {
    local mesg="$1"; shift
    # shellcheck disable=SC2059
    printf "${GREEN}==>${ALL_OFF}${BOLD} ${mesg}${ALL_OFF}\n" "$@" >&2
}

info() {
    local mesg="$1"; shift
    # shellcheck disable=SC2059
    printf "${YELLOW} -->${ALL_OFF}${BOLD} ${mesg}${ALL_OFF}\n" "$@" >&2
}

error() {
    local mesg="$1"; shift
    # shellcheck disable=SC2059
    printf "${RED}==> ERROR:${ALL_OFF}${BOLD} ${mesg}${ALL_OFF}\n" "$@" >&2
}

cleanup() {
    exit "${1:-0}"
}

die() {
    (($#)) && error "$@"
    cleanup 255
}

if [ "$EUID" -ne 0 ]; then
    die "Please, run script as root or with sudo privileges"
fi

info "Copying files to appropriate locations..."

sudo -u $SUDO_USER mkdir -pv $SUDO_HOME/.local/bin
sudo -u $SUDO_USER mkdir -pv $SUDO_HOME/.config
mkdir -pv /etc
mkdir -pv /etc/polkit-1/rules.d

sudo -u $SUDO_USER cp -v $PWD/gamemode.sh $SUDO_HOME/.local/bin/gamemode.sh
sudo -u $SUDO_USER cp -v $PWD/gamemode.ini $SUDO_HOME/.config/gamemode.ini
cp -rv $PWD/throttled.d /etc/throttled.d
cp -rv $PWD/thinkfan.d /etc/thinkfan.d
cp -v $PWD/90-gamemode-sh.rules /etc/polkit-1/rules.d/90-gamemode-sh.rules

info "Installing packages"

systemctl disable power-profiles-daemon --now || true
pacman -Rns power-profiles-daemon --noconfirm || true
pacman -S tlp tlp-pd throttled upower --noconfirm --needed
if command -v paru &>/dev/null; then
    paru -S thinkfan --noconfirm --needed
elif command -v yay &>/dev/null; then
    yay -S thinkfan --noconfirm --needed
elif command -v pacman &>/dev/null; then
    pacman -S paru --noconfirm --needed
    paru -S thinkfan --noconfirm --needed
else
    die "No supported package manager found. Please install thinkfan manually."
fi

info "Linking binary"
ln -sfv /usr/bin/tlpctl /usr/local/bin/powerprofilesctl

info "Enabling services"
systemctl enable --now tlp tlp-pd throttled thinkfan upower

msg "Installation complete. You can now use gamemode.sh to start and end gamemode."