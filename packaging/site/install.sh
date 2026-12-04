#!/bin/sh
# Adds the APT or RPM repositories of skopeo, buildah and podman, together with the ones
# of containers-community for netavark, aardvark-dns and containers-common: Podman 6
# needs netavark and aardvark-dns 2.0 and the configuration of containers-common 0.68,
# which most distributions don't ship yet. Each project signs with its own key; the
# .sources and .repo files carry or name it.
#
#   curl -fsSL https://podman-container-tools-community.github.io/distribution/install.sh | sudo sh
#
# Then install a tool with apt, dnf or zypper, for example `sudo apt install podman`.
# Running the script again rewrites the same files.
set -eu

PCTC=https://podman-container-tools-community.github.io/distribution
CC=https://containers-community.github.io/distribution

log() {
  printf '%s\n' "$*" >&2
}

die() {
  log "install.sh: $*"
  exit 1
}

# download URL FILE
download() {
  curl -fsSL -o "$2.tmp" "$1" || {
    rm -f "$2.tmp"
    die "could not download $1"
  }
  chmod 0644 "$2.tmp"
  mv "$2.tmp" "$2"
  log "wrote $2"
}

setup_apt() {
  for tool in skopeo buildah podman; do
    download "${PCTC}/apt/${tool}.sources" "/etc/apt/sources.list.d/${tool}.sources"
  done
  for tool in netavark aardvark-dns containers-common; do
    download "${CC}/apt/${tool}.sources" "/etc/apt/sources.list.d/${tool}.sources"
  done
  apt-get update
}

setup_dnf() {
  for tool in skopeo buildah podman; do
    download "${PCTC}/rpm/${tool}.repo" "/etc/yum.repos.d/${tool}.repo"
  done
  for tool in netavark aardvark-dns; do
    download "${CC}/rpm/${tool}.repo" "/etc/yum.repos.d/${tool}.repo"
  done
  dnf makecache
}

setup_zypper() {
  for tool in skopeo buildah podman; do
    download "${PCTC}/rpm/${tool}.repo" "/etc/zypp/repos.d/${tool}.repo"
  done
  zypper --gpg-auto-import-keys refresh
}

[ "$(id -u)" -eq 0 ] || die "run as root: curl -fsSL ${PCTC}/install.sh | sudo sh"
command -v curl >/dev/null || die "curl is missing"

if command -v apt-get >/dev/null; then
  setup_apt
  manager=apt
elif command -v dnf >/dev/null; then
  setup_dnf
  manager=dnf
elif command -v zypper >/dev/null; then
  setup_zypper
  manager=zypper
else
  die "found neither apt-get, dnf nor zypper"
fi

log ""
log "Done. Install a tool with: sudo ${manager} install podman (or skopeo, buildah)"
