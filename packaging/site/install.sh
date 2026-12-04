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
#
# The crun of Debian 12 and Ubuntu 24.04 (1.8, 1.14) is too old for these podman and
# buildah builds ("unknown version specified"), so there the script makes runc the
# default runtime in /etc/containers/containers.conf.d/; install runc with podman.
# Fedora 43 and 44 ship containers-common 0.67, so dnf keeps Podman 5 there by itself.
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
  # shellcheck disable=SC1091 # the distribution's file
  codename="$(. /etc/os-release && echo "${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}")"
  case "${codename}" in
  bookworm | noble)
    mkdir -p /etc/containers/containers.conf.d
    printf '# install.sh: crun on %s is too old, use runc\n[engine]\nruntime = "runc"\n' \
      "${codename}" >/etc/containers/containers.conf.d/50-runc.conf
    log "wrote /etc/containers/containers.conf.d/50-runc.conf: crun on ${codename} is too old"
    packages="podman runc"
    ;;
  esac
  apt-get update </dev/null
}

setup_dnf() {
  for tool in skopeo buildah podman; do
    download "${PCTC}/rpm/${tool}.repo" "/etc/yum.repos.d/${tool}.repo"
  done
  for tool in netavark aardvark-dns; do
    download "${CC}/rpm/${tool}.repo" "/etc/yum.repos.d/${tool}.repo"
  done
  # -y imports both keys; stdin is the script itself with curl | sh.
  dnf -y makecache </dev/null
}

setup_zypper() {
  for tool in skopeo buildah podman; do
    download "${PCTC}/rpm/${tool}.repo" "/etc/zypp/repos.d/${tool}.repo"
  done
  zypper --non-interactive --gpg-auto-import-keys refresh </dev/null
}

[ "$(id -u)" -eq 0 ] || die "run as root: curl -fsSL ${PCTC}/install.sh | sudo sh"
command -v curl >/dev/null || die "curl is missing"

packages=podman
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
log "Done. Install a tool with: sudo ${manager} install ${packages} (or skopeo, buildah)"
