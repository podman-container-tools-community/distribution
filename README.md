# distribution

APT and RPM repositories for the community builds of
[skopeo](https://github.com/podman-container-tools-community/skopeo),
[buildah](https://github.com/podman-container-tools-community/buildah) and
[podman](https://github.com/podman-container-tools-community/podman). Every release
stays installable, not only the newest one.

Each tool has its own repository. Podman 6 also needs netavark and aardvark-dns 2.0 and
the configuration of containers-common 0.68, which most distributions don't ship yet;
[containers-community](https://github.com/containers-community) packages them in
[its own repositories](https://containers-community.github.io/distribution/), signed with
its own key. Add those too for buildah and podman.

## Quick setup

```sh
curl -fsSL https://podman-container-tools-community.github.io/distribution/install.sh | sudo sh
sudo apt install podman # or: sudo dnf install podman, sudo zypper install podman
```

[`install.sh`](packaging/site/install.sh) adds the repositories of skopeo, buildah and
podman and those of containers-community (with dnf only where the distribution's
netavark is older than 2.0, and not on openSUSE), and on Debian 12 and Ubuntu 24.04
makes runc podman's runtime (see [Podman 6](#podman-6)). It imports the signing keys
of these repositories only and changes nothing else; the sections below do the same by
hand.

## Debian and Ubuntu

Debian 12, Ubuntu 22.04 and later. The examples install podman; use `skopeo` or
`buildah` in place of `podman` for the others.

```sh
sudo apt update
sudo apt install ca-certificates curl
curl -fsSL https://podman-container-tools-community.github.io/distribution/apt/podman.sources |
  sudo tee /etc/apt/sources.list.d/podman.sources
# buildah and podman: netavark, aardvark-dns and containers-common from containers-community
for tool in netavark aardvark-dns containers-common; do
  curl -fsSL "https://containers-community.github.io/distribution/apt/${tool}.sources" |
    sudo tee "/etc/apt/sources.list.d/${tool}.sources"
done
sudo apt update
sudo apt install podman
```

On Debian 12 and Ubuntu 24.04, also [use runc](#debian-12-and-ubuntu-2404-runc).

The `.sources` files carry the signing keys. apt reads the index from GitHub Pages and
downloads the packages from the tools' GitHub releases.

An older release: `apt list -a podman` shows all versions,
`sudo apt install --allow-downgrades podman=<version>` installs one.

## RHEL, CentOS Stream, AlmaLinux and Rocky Linux

```sh
sudo dnf -y install dnf-plugins-core
sudo dnf config-manager \
  --add-repo https://podman-container-tools-community.github.io/distribution/rpm/podman.repo
# buildah and podman: netavark and aardvark-dns from containers-community
for tool in netavark aardvark-dns; do
  sudo dnf config-manager \
    --add-repo "https://containers-community.github.io/distribution/rpm/${tool}.repo"
done
sudo dnf install podman
```

## Fedora

```sh
sudo dnf config-manager addrepo \
  --from-repofile=https://podman-container-tools-community.github.io/distribution/rpm/podman.repo
# buildah and podman: netavark and aardvark-dns from containers-community
for tool in netavark aardvark-dns; do
  sudo dnf config-manager addrepo \
    --from-repofile="https://containers-community.github.io/distribution/rpm/${tool}.repo"
done
sudo dnf install podman
```

An older release: `dnf list --showduplicates podman` shows all versions,
`sudo dnf install podman-<version>` installs one.

## openSUSE

```sh
sudo zypper addrepo \
  https://podman-container-tools-community.github.io/distribution/rpm/podman.repo
sudo zypper install podman
```

zypper reads the index from GitHub Pages and downloads the packages from the tool's
GitHub releases. The packages install on openSUSE from the next release of each tool on;
older releases require `containers-common`, which openSUSE does not have
(openSUSE's package is `libcontainers-common`).

An older release: `zypper search -s podman` shows all versions,
`sudo zypper install --oldpackage podman=<version>` installs one.

## Good to know

- Once a repository is added, upgrades keep the tool on these builds: with apt through
  the packages' epoch, with dnf and zypper through the repository's `priority=10`. The
  same holds for netavark, aardvark-dns and containers-common from containers-community.
- The other runtime helpers, such as `conmon`, `crun` and `passt`, come from your
  distribution. buildah and podman don't install on Ubuntu 22.04, which has no passt.
- Back to your distribution's package: remove the `.sources` or `.repo` file, then run
  `sudo apt update` and `sudo apt install --allow-downgrades podman=<version>`, or
  `sudo dnf distro-sync podman`.
- New releases show up here a few minutes after they are published in the tool repository.
- Set up before December 2026? The apt setup changed: replace
  `/etc/apt/sources.list.d/podman.sources` with the file above and remove
  `/etc/apt/keyrings/podman-container-tools-community.asc`. The old one no longer gets
  new releases. `.repo` files keep working.

## Podman 6

Podman 6 needs netavark and aardvark-dns 2.0 and the configuration of containers-common
0.68. Add the containers-community repositories and apt or dnf installs them where your
distribution's are older; without them Podman 6 can't start containers on Debian, Ubuntu
and RHEL 9. Tested weekly with the setup above:

| Distribution | `apt install podman` / `dnf install podman` gives |
|---|---|
| Debian 12, Ubuntu 24.04 | Podman 6, with [runc](#debian-12-and-ubuntu-2404-runc) |
| Debian 13, Ubuntu 26.04 | Podman 6 |
| Fedora 43, 44 | Podman 5, as Fedora's containers-common is 0.67; Podman 6 follows with 0.68 |
| RHEL 9, 10 and rebuilds | Podman 6 |

Followed an earlier version of this page and kept Podman 5? Delete
`/etc/apt/preferences.d/podman`, or the `excludepkgs=podman-6*` line in
`/etc/yum.repos.d/podman.repo`, add the containers-community repositories and upgrade.

### Debian 12 and Ubuntu 24.04: runc

Their crun (1.8, 1.14) is too old for these podman and buildah builds: containers fail
with `crun: unknown version specified`, also with Podman 5. Use runc instead
(`install.sh` does this):

```sh
sudo mkdir -p /etc/containers/containers.conf.d
printf '[engine]\nruntime = "runc"\n' |
  sudo tee /etc/containers/containers.conf.d/50-runc.conf
sudo apt install podman runc
```

Delete the file once your distribution has crun 1.21 or newer.

## Signing keys

One key signs these repositories and the skopeo, buildah and podman packages:
[`packaging/gpg.asc`](packaging/gpg.asc), fingerprint
`59E1 335F 8162 F5DF FE1D 4DA9 7243 E2C2 DA62 80BC`.

containers-community signs its repositories and packages with its own key,
[`gpg.asc`](https://containers-community.github.io/distribution/gpg.asc), fingerprint
`B9D5 3525 D52C 03C8 56ED 38D3 54CB 7EDE 7DE7 72B1`.

## Contributing

How the repositories are built: [`CONTRIBUTING.md`](CONTRIBUTING.md).

## License

[Apache-2.0](LICENSE). The packages are covered by the licenses of the upstream projects.
