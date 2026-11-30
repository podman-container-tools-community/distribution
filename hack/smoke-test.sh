#!/usr/bin/env bash
# Installs a tool from the indexes hack/build.sh wrote, in Debian and Fedora containers:
# the newest version, then the oldest one, so the index has to carry every release.
#
#   hack/smoke-test.sh <site> <apt-out> <public key> <tool>
#
# A local server stands in for both hosts: it serves <site> under /pages/ and
# <apt-out>/<tool> as this repository's apt-<tool> release, and redirects everything else
# to github.com. So apt and dnf read the new indexes and still download the packages from
# the tool's real release assets, like they do from the published repository.
set -euo pipefail

site="$(realpath "$1")"
apt_out="$(realpath "$2")"
key="$(realpath "$3")"
tool="$4"
repository="${GITHUB_REPOSITORY:-podman-container-tools-community/distribution}"
owner="${repository%%/*}"
name="${repository#*/}"
port=8780
work="$(mktemp -d)"
trap 'kill "${server}" 2>/dev/null || true; rm -rf "${work}"' EXIT

mkdir -p "${work}/root/${owner}/${name}/releases/download"
ln -s "${apt_out}/${tool}" "${work}/root/${owner}/${name}/releases/download/apt-${tool}"
ln -s "${site}" "${work}/root/pages"
cat >"${work}/server.py" <<'EOF'
import http.server, os, sys
class Handler(http.server.SimpleHTTPRequestHandler):
    def send_head(self):
        if not os.path.exists(self.translate_path(self.path)):
            self.send_response(302)
            self.send_header("Location", "https://github.com" + self.path)
            self.end_headers()
            return None
        return super().send_head()
os.chdir(sys.argv[1])
http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[2])), Handler).serve_forever()
EOF
python3 -I "${work}/server.py" "${work}/root" "${port}" 2>/dev/null &
server=$!
sleep 1

local_url="http://127.0.0.1:${port}"
# The published files, pointed at the local server and the key that signed this build.
sed "s#https://github.com/#${local_url}/#" "${site}/apt/${tool}.sources" |
  awk -v k="$(sed 's/^$/./; s/^/    /' "${key}")" '/^Signed-By:/ { print; print k; exit } { print }' \
    >"${work}/${tool}.sources"
sed "s#^baseurl=.*#baseurl=${local_url}/pages/rpm/${tool}/#; s#^gpgkey=.*#gpgkey=file:///key.asc#" \
  "${site}/rpm/${tool}.repo" >"${work}/${tool}.repo"
# The packages are signed with the release key, repomd.xml with the build's key.
cat "${key}" "${site}/gpg.asc" >"${work}/key.asc"

# Newest first. The newest release may need runtime helpers newer than the test
# distribution has (Podman 6 needs netavark 2.0, Debian 13 ships 1.x, see the podman
# README), so each container installs the newest release its distribution can satisfy,
# then the oldest release.
versions="$(awk '/^Version:/ { print $2 }' "${apt_out}/${tool}/Packages" | sort -urV | tr '\n' ' ')"
oldest="${versions% }"
oldest="${oldest##* }"
echo "${tool}: testing the newest installable release and ${oldest}"

docker run --rm --network host \
  -v "${work}/${tool}.sources:/etc/apt/sources.list.d/${tool}.sources:ro" \
  docker.io/library/debian:trixie sh -euc "
    apt-get update
    # The packages come from github.com over HTTPS; the slim image has no CA bundle.
    apt-get install -y --no-install-recommends ca-certificates
    for version in ${versions}; do
      apt-get install -s --no-install-recommends ${tool}=\${version} >/dev/null 2>&1 || continue
      echo \"installing ${tool} \${version}\"
      apt-get install -y --no-install-recommends ${tool}=\${version}
      break
    done
    ${tool} --version
    apt-get install -y --no-install-recommends --allow-downgrades ${tool}=${oldest}
    ${tool} --version"

# rpm versions carry no epoch.
docker run --rm --network host \
  -v "${work}/${tool}.repo:/etc/yum.repos.d/${tool}.repo:ro" \
  -v "${work}/key.asc:/key.asc:ro" \
  registry.fedoraproject.org/fedora:43 sh -euc "
    dnf -y makecache
    for version in ${versions}; do
      version=\${version#*:}
      dnf -y install ${tool}-\${version} && break
    done
    ${tool} --version
    dnf -y downgrade ${tool}-${oldest#*:} || dnf -y install --allowerasing ${tool}-${oldest#*:}
    ${tool} --version"
