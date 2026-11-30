#!/usr/bin/env bash
# Builds the package repository indexes for the published releases of the tool
# repositories. Packages are never copied: every index entry points at the .deb or .rpm
# asset of the tool's own GitHub release.
#
#   hack/build.sh <site> <apt-out>
#
# <site> is the GitHub Pages site (a checkout of the gh-pages branch, empty on the first
# run). It gets the RPM repositories (rpm/<tool>/repodata, entries carry an xml:base of
# the release download URL), the .repo and .sources files and the public key. It also
# keeps the state between runs: state/<tool>.txt lists the releases a tool's indexes
# were built from, rpm/<tool>/releases/<tag>/ the per-release RPM metadata, and
# apt/<tool>/<tag>.Packages the index stanzas of each release's .debs. So a run only
# downloads the packages of new releases and skips a tool whose releases did not change.
#
# <apt-out>/<tool>/ gets the APT index (Packages, Packages.xz, Release, InRelease,
# Release.gpg) of every tool whose releases changed, for the release apt-<tool> of this
# repository. apt reads it as a flat repository with the URI https://github.com/<org>/
# and the suite <repo>/releases/download/apt-<tool>/: a flat repository's Filename is
# relative to the URI, so Filename <tool>/releases/download/<tag>/<file>.deb is the
# tool's release asset.
#
# Environment:
#   GITHUB_REPOSITORY  this repository, owner/name (default
#                      podman-container-tools-community/distribution)
#   TOOLS              tool repositories in the same owner (default: skopeo buildah podman)
#   GPG_FINGERPRINT    key that signs InRelease, Release.gpg and repomd.xml.asc; unset
#                      builds unsigned indexes (pull requests)
#   GPG_PASSPHRASE     passphrase of that key
#   GITHUB_TOKEN       optional, for the GitHub API rate limit
#   PAGES_URL          URL of the Pages site (default https://<owner>.github.io/<name>)
#   FORCE              true rebuilds every tool even if its releases did not change
set -euo pipefail

site="$(realpath "${1:?usage: hack/build.sh <site> <apt-out>}")"
apt_out="$(realpath -m "${2:?usage: hack/build.sh <site> <apt-out>}")"
repository="${GITHUB_REPOSITORY:-podman-container-tools-community/distribution}"
owner="${repository%%/*}"
name="${repository#*/}"
tools="${TOOLS:-skopeo buildah podman}"
pages_url="${PAGES_URL:-https://${owner}.github.io/${name}}"
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

curl_args=(--fail --silent --show-error --location --retry 5 --retry-all-errors)
api_args=(-H "Accept: application/vnd.github+json")
if [[ -n "${GITHUB_TOKEN:-}" ]]; then
  api_args+=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
fi

sign() {
  gpg --batch --yes --pinentry-mode loopback --passphrase-fd 0 \
    --local-user "${GPG_FINGERPRINT}" "$@" <<<"${GPG_PASSPHRASE:-}"
}

# Published releases with a version tag as "<tag> <asset name> <download url>" lines,
# for the .deb and .rpm assets.
releases() {
  local tool="$1" page=1 out
  while :; do
    out="$(curl "${curl_args[@]}" "${api_args[@]}" \
      "https://api.github.com/repos/${owner}/${tool}/releases?per_page=100&page=${page}")"
    [[ "$(jq length <<<"${out}")" != 0 ]] || break
    jq -r '.[] | select(.draft == false and (.tag_name | test("^v[0-9]+\\.[0-9]+\\.[0-9]+$")))
      | .tag_name as $tag | .assets[]
      | select(.name | test("\\.(deb|rpm)$"))
      | "\($tag) \(.name) \(.browser_download_url) \(.id)"' <<<"${out}"
    page=$((page + 1))
  done | sort
}

apt_index() {
  local tool="$1" tags="$2" assets="$3"
  local tag cached dir="${apt_out}/${tool}" suite
  suite="${name}/releases/download/apt-${tool}/"
  mkdir -p "${site}/apt/${tool}" "${dir}"
  for tag in ${tags}; do
    cached="${site}/apt/${tool}/${tag}.Packages"
    [[ ! -s "${cached}" ]] || continue
    mkdir -p "${work}/deb/${tool}/${tag}"
    awk -v tag="${tag}" '$1 == tag && $2 ~ /\.deb$/ { print $3 }' <<<"${assets}" |
      while read -r url; do
        curl "${curl_args[@]}" -o "${work}/deb/${tool}/${tag}/${url##*/}" "${url}"
      done
    # Run in the parent directory, the stanzas get Filename: <tag>/<file>.deb.
    (cd "${work}/deb/${tool}" && apt-ftparchive packages "${tag}") |
      sed "s#^Filename: #Filename: ${tool}/releases/download/#" >"${work}/Packages"
    mv "${work}/Packages" "${cached}"
    rm -rf "${work}/deb/${tool}/${tag}"
  done
  # Releases that are gone upstream leave the index.
  for cached in "${site}/apt/${tool}"/*.Packages; do
    tag="$(basename "${cached}" .Packages)"
    grep -qxF "${tag}" <<<"${tags}" || rm -f "${cached}"
  done
  # apt-ftparchive ends every stanza with an empty line.
  for tag in ${tags}; do
    cat "${site}/apt/${tool}/${tag}.Packages"
  done >"${dir}/Packages"
  xz -9 --keep --force "${dir}/Packages"
  (
    cd "${dir}"
    apt-ftparchive \
      -o "APT::FTPArchive::Release::Origin=${owner}" \
      -o "APT::FTPArchive::Release::Label=${tool}" \
      -o "APT::FTPArchive::Release::Suite=${suite}" \
      -o "APT::FTPArchive::Release::Architectures=amd64 arm64" \
      -o "APT::FTPArchive::Release::Description=${tool} from ${owner}" \
      release . >"${work}/Release"
    mv "${work}/Release" Release
    if [[ -n "${GPG_FINGERPRINT:-}" ]]; then
      sign --clearsign -o InRelease Release
      sign --armor --detach-sign -o Release.gpg Release
    fi
  )
}

rpm_repo() {
  local tool="$1" tags="$2" assets="$3"
  local tag dir="${site}/rpm/${tool}"
  mkdir -p "${dir}/releases"
  for tag in ${tags}; do
    local meta="${dir}/releases/${tag}"
    [[ ! -s "${meta}/repodata/repomd.xml" ]] || continue
    local rpms="${work}/rpm/${tool}/${tag}"
    mkdir -p "${rpms}" "${meta}"
    awk -v tag="${tag}" '$1 == tag && $2 ~ /\.rpm$/ { print $3 }' <<<"${assets}" |
      while read -r url; do
        curl "${curl_args[@]}" -o "${rpms}/${url##*/}" "${url}"
      done
    createrepo_c --quiet --no-database --simple-md-filenames \
      --baseurl "https://github.com/${owner}/${tool}/releases/download/${tag}/" \
      --outputdir "${meta}" "${rpms}"
    rm -rf "${rpms}"
  done
  for meta in "${dir}/releases"/*/; do
    tag="$(basename "${meta}")"
    grep -qxF "${tag}" <<<"${tags}" || rm -rf "${meta}"
  done
  local merge=()
  for tag in ${tags}; do
    merge+=(--repo "file://${dir}/releases/${tag}/")
  done
  rm -rf "${dir}/repodata" "${work}/merged"
  # mergerepo_c keeps each package's xml:base. --all: every version, not only the newest.
  mergerepo_c --all --no-database --omit-baseurl --outputdir "${work}/merged" "${merge[@]}" >/dev/null
  mv "${work}/merged/repodata" "${dir}/repodata"
  if [[ -n "${GPG_FINGERPRINT:-}" ]]; then
    sign --armor --detach-sign -o "${dir}/repodata/repomd.xml.asc" "${dir}/repodata/repomd.xml"
  fi
}

static_files() {
  local tool="$1" key
  key="$(sed 's/^$/./; s/^/    /' "${root}/packaging/gpg.asc")"
  mkdir -p "${site}/apt" "${site}/rpm"
  cat >"${site}/apt/${tool}.sources" <<EOF
Types: deb
URIs: https://github.com/${owner}/
Suites: ${name}/releases/download/apt-${tool}/
Signed-By:
${key}
EOF
  # priority wins over the distribution's package whatever its epoch (RHEL's skopeo and
  # podman are higher than ours).
  cat >"${site}/rpm/${tool}.repo" <<EOF
[${owner}-${tool}]
name=${tool} from ${owner}
baseurl=${pages_url}/rpm/${tool}/
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=${pages_url}/gpg.asc
priority=10
EOF
}

mkdir -p "${site}/state"
cp "${root}/packaging/gpg.asc" "${site}/gpg.asc"
cp -r "${root}/packaging/site/." "${site}/"
touch "${site}/.nojekyll"

for tool in ${tools}; do
  assets="$(releases "${tool}")"
  tags="$(awk '{ print $1 }' <<<"${assets}" | sort -uV)"
  if [[ -z "${tags}" ]]; then
    echo "::error::no releases of ${owner}/${tool}"
    exit 1
  fi
  static_files "${tool}"
  # Asset ids change when a release's assets are uploaded again.
  state="$(awk '{ print $1, $2, $4 }' <<<"${assets}")"
  if [[ "${FORCE:-false}" != true && -f "${site}/state/${tool}.txt" ]] &&
    [[ "$(cat "${site}/state/${tool}.txt")" == "${state}" ]]; then
    echo "${tool}: unchanged ($(wc -l <<<"${tags}") releases)"
    continue
  fi
  echo "${tool}: building indexes for $(wc -l <<<"${tags}") releases"
  apt_index "${tool}" "${tags}" "${assets}"
  rpm_repo "${tool}" "${tags}" "${assets}"
  printf '%s\n' "${state}" >"${site}/state/${tool}.txt"
done
