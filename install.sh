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
# default runtime in /etc/containers/containers.conf.d/; install runc with podman. On
# other releases it removes that file again, if it wrote it.
# With dnf, the containers-community repositories are added only where the
# distribution's netavark is older than 2.0.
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
  runc=/etc/containers/containers.conf.d/50-runc.conf
  case "${codename}" in
  bookworm | noble)
    mkdir -p /etc/containers/containers.conf.d
    printf '# install.sh: crun on %s is too old, use runc\n[engine]\nruntime = "runc"\n' \
      "${codename}" >"${runc}"
    log "wrote ${runc}: crun on ${codename} is too old"
    packages="podman runc"
    ;;
  *)
    # Left by this script before an upgrade of the distribution.
    if [ -f "${runc}" ] && head -n 1 "${runc}" | grep -q '^# install.sh: '; then
      rm -f "${runc}"
      log "removed ${runc}: crun on ${codename:-this release} is new enough"
    fi
    ;;
  esac
  # Ubuntu 22.04 has no passt, which podman and buildah depend on.
  if [ "${codename}" = jammy ]; then
    packages=skopeo
    others="podman and buildah don't install on Ubuntu 22.04, which has no passt"
  fi
  apt-get update </dev/null
}

setup_dnf() {
  # RHEL 10 ships netavark 2 itself. Asked first, while the repository
  # keys may not be imported yet; a run that added the containers-community
  # repositories before keeps them. No answer: add them.
  netavark=""
  if [ ! -f /etc/yum.repos.d/netavark.repo ]; then
    netavark="$(dnf -q repoquery --latest-limit=1 --qf '%{version}\n' netavark </dev/null 2>/dev/null | head -n 1)" || netavark=""
  fi
  repos=""
  for tool in skopeo buildah podman; do
    download "${PCTC}/rpm/${tool}.repo" "/etc/yum.repos.d/${tool}.repo"
    repos="${repos} --repo podman-container-tools-community-${tool}"
  done
  case "${netavark}" in
  [2-9].* | [1-9][0-9]*.*)
    log "netavark ${netavark} is in the distribution: containers-community repositories not needed"
    ;;
  *)
    for tool in netavark aardvark-dns; do
      download "${CC}/rpm/${tool}.repo" "/etc/yum.repos.d/${tool}.repo"
      repos="${repos} --repo containers-community-${tool}"
    done
    ;;
  esac
  # -y imports the keys, and only of these repositories; stdin is the script itself
  # with curl | sh.
  # shellcheck disable=SC2086 # repos holds options
  dnf -y makecache ${repos} </dev/null
}

setup_zypper() {
  for tool in skopeo buildah podman; do
    download "${PCTC}/rpm/${tool}.repo" "/etc/zypp/repos.d/${tool}.repo"
  done
  # The key is imported for these repositories only.
  zypper --non-interactive --gpg-auto-import-keys refresh \
    podman-container-tools-community-skopeo podman-container-tools-community-buildah \
    podman-container-tools-community-podman </dev/null
}

[ "$(id -u)" -eq 0 ] || die "run as root: curl -fsSL ${PCTC}/install.sh | sudo sh"
command -v curl >/dev/null || die "curl is missing"

packages=podman
others="or skopeo, buildah"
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
log "Done. Install a tool with: sudo ${manager} install ${packages} (${others})"
