#!/bin/sh
# Adds the APT or RPM repository of podman-container-tools-community: skopeo, buildah and
# podman, and netavark, aardvark-dns and containers-common, which Podman 6 needs (netavark
# and aardvark-dns 2.0, the configuration of containers-common 0.68) and most
# distributions don't ship yet. The .sources and .repo files carry or name the key.
#
#   curl -fsSL https://podman-container-tools-community.github.io/distribution/install.sh | sudo sh
#
# Then install a tool with apt, dnf or zypper, for example `sudo apt install podman`.
# Running the script again rewrites the same files. It also removes the per-tool files
# that earlier versions of it wrote (skopeo, buildah, podman, and netavark, aardvark-dns
# and containers-common of containers-community): those repositories are gone.
# A second .repo file with this repository, from a setup by hand, is removed as well.
#
# The crun of Debian 12 and Ubuntu 24.04 (1.8, 1.14) is too old for these podman and
# buildah builds ("unknown version specified"), so there the script makes runc the
# default runtime in /etc/containers/containers.conf.d/; install runc with podman. On
# other releases it removes that file again, if it wrote it.
# With dnf, netavark and aardvark-dns are excluded from the repository where the
# distribution's netavark is 2.0 or newer already.
# Fedora 43 and 44 ship containers-common 0.67, so dnf keeps Podman 5 there by itself.
set -eu

PAGES=https://podman-container-tools-community.github.io/distribution
REPO_FILE=podman-container-tools-community
REPO_ID=podman-container-tools-community-packages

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

# remove_old DIR EXTENSION: the per-tool files of earlier versions of this script, and
# only if they point at our Pages sites.
remove_old() {
  for tool in skopeo buildah podman netavark aardvark-dns containers-common; do
    file="$1/${tool}.$2"
    if [ -f "${file}" ] &&
      grep -qE '(podman-container-tools-community|containers-community)\.github\.io/distribution' "${file}"; then
      rm -f "${file}"
      log "removed ${file}: replaced by ${REPO_FILE}.$2"
    fi
  done
}

# remove_same DIR FILE: other .repo files that define our repository, such as the
# packages.repo that dnf config-manager writes or the one zypper addrepo names after the
# repository. Two files with the same repository are an error for dnf and zypper.
remove_same() {
  # sh has no local variables: the callers use "file".
  for other in "$1"/*.repo; do
    if [ -f "${other}" ] && [ "${other}" != "$2" ] && grep -qxF "[${REPO_ID}]" "${other}"; then
      rm -f "${other}"
      log "removed ${other}: replaced by $2"
    fi
  done
}

setup_apt() {
  remove_old /etc/apt/sources.list.d sources
  download "${PAGES}/apt/packages.sources" "/etc/apt/sources.list.d/${REPO_FILE}.sources"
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
    # The file applies to a podman that is installed already, too.
    if command -v podman >/dev/null && ! command -v runc >/dev/null; then
      log "podman is installed and now uses runc, which is missing: run apt-get install runc"
    fi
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
  remove_old /etc/yum.repos.d repo
  # RHEL 10 ships netavark 2 itself. Asked without our repository, while its key may not
  # be imported yet. No answer: take ours.
  file="/etc/yum.repos.d/${REPO_FILE}.repo"
  remove_same /etc/yum.repos.d "${file}"
  without=""
  [ ! -f "${file}" ] || without="--disablerepo=${REPO_ID}"
  # shellcheck disable=SC2086 # without is an option or nothing
  netavark="$(dnf -q repoquery ${without} --latest-limit=1 --qf '%{version}\n' netavark </dev/null 2>/dev/null | head -n 1)" || netavark=""
  download "${PAGES}/rpm/packages.repo" "${file}"
  case "${netavark}" in
  [2-9].* | [1-9][0-9]*.*)
    echo "excludepkgs=netavark aardvark-dns" >>"${file}"
    log "netavark ${netavark} is in the distribution: netavark and aardvark-dns excluded from ${REPO_ID}"
    ;;
  esac
  # -y imports the key, and only of this repository; stdin is the script itself with
  # curl | sh.
  dnf -y makecache --repo "${REPO_ID}" </dev/null
}

setup_zypper() {
  remove_old /etc/zypp/repos.d repo
  remove_same /etc/zypp/repos.d "/etc/zypp/repos.d/${REPO_FILE}.repo"
  download "${PAGES}/rpm/packages.repo" "/etc/zypp/repos.d/${REPO_FILE}.repo"
  # The key is imported for this repository only.
  zypper --non-interactive --gpg-auto-import-keys refresh "${REPO_ID}" </dev/null
}

[ "$(id -u)" -eq 0 ] || die "run as root: curl -fsSL ${PAGES}/install.sh | sudo sh"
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
