# distribution

One APT and one RPM repository for the community builds of
[skopeo](https://github.com/podman-container-tools-community/skopeo),
[buildah](https://github.com/podman-container-tools-community/buildah),
[podman](https://github.com/podman-container-tools-community/podman),
[netavark](https://github.com/podman-container-tools-community/netavark),
[aardvark-dns](https://github.com/podman-container-tools-community/aardvark-dns) and
[containers-common](https://github.com/podman-container-tools-community/containers-common).
Every release stays installable, not only the newest one.

Podman 6 needs netavark and aardvark-dns 2.0 and the configuration of containers-common
0.68, which most distributions don't ship yet; the same repository has them.

## Quick setup

```sh
curl -fsSL https://podman-container-tools-community.github.io/distribution/install.sh | sudo sh
sudo apt install podman # or: sudo dnf install podman, sudo zypper install podman
```

[`install.sh`](packaging/site/install.sh) adds the repository, removes the per-tool
files of earlier setups, with dnf excludes netavark and aardvark-dns where the
distribution's netavark is 2.0 or newer, and on Debian 12 and Ubuntu 24.04 makes runc
podman's runtime (see [Podman 6](#podman-6)). It imports the signing key of this
repository only and changes nothing else; the sections below do the same by hand.

## Debian and Ubuntu

Debian 12, Ubuntu 22.04 and later. The examples install podman; use `skopeo` or
`buildah` in place of `podman` for the others.

```sh
sudo apt update
sudo apt install ca-certificates curl
curl -fsSL https://podman-container-tools-community.github.io/distribution/apt/packages.sources |
  sudo tee /etc/apt/sources.list.d/podman-container-tools-community.sources
sudo apt update
sudo apt install podman
```

On Debian 12 and Ubuntu 24.04, also [use runc](#debian-12-and-ubuntu-2404-runc).

The `.sources` file carries the signing key. apt reads the index from GitHub Pages and
downloads the packages from the tools' GitHub releases.

An older release: `apt list -a podman` shows all versions,
`sudo apt install --allow-downgrades podman=<version>` installs one.

## RHEL, CentOS Stream, AlmaLinux and Rocky Linux

```sh
sudo dnf -y install dnf-plugins-core
sudo dnf config-manager --add-repo https://podman-container-tools-community.github.io/distribution/rpm/packages.repo
sudo dnf install podman
```

RHEL 10 and its rebuilds ship netavark 2 themselves; to keep theirs, add
`excludepkgs=netavark aardvark-dns` to `/etc/yum.repos.d/packages.repo`.

## Fedora

```sh
sudo dnf config-manager addrepo --from-repofile=https://podman-container-tools-community.github.io/distribution/rpm/packages.repo
sudo dnf install podman
```

An older release: `dnf list --showduplicates podman` shows all versions,
`sudo dnf install podman-<version>` installs one.

## openSUSE

```sh
sudo zypper addrepo https://podman-container-tools-community.github.io/distribution/rpm/packages.repo
sudo zypper install podman
```

zypper reads the index from GitHub Pages and downloads the packages from the tools'
GitHub releases. The packages install on openSUSE from the next release of each tool on;
older releases require `containers-common`, which openSUSE does not have
(openSUSE's package is `libcontainers-common`).

An older release: `zypper search -s podman` shows all versions,
`sudo zypper install --oldpackage podman=<version>` installs one.

## Good to know

- Once the repository is added, upgrades move all six packages to these builds, also the
  ones you installed from your distribution before: with apt through the packages'
  epoch, with dnf and zypper through the repository's `priority=10`. `apt upgrade`
  replaces netavark, aardvark-dns and buildah and holds podman back; `apt full-upgrade`
  replaces podman as well, which is a new major version on most distributions.
- Podman 6 no longer reads the BoltDB database that Podman before 4.8 created, on
  Debian 12 for example. After the upgrade, reboot or run
  `sudo podman system migrate --migrate-db` while no other podman process runs, and the
  same without `sudo` for each rootless user.
- Only one tool from here, the rest from your distribution? See
  [One tool only](#one-tool-only).
- The other runtime helpers, such as `conmon`, `crun` and `passt`, come from your
  distribution. buildah and podman don't install on Ubuntu 22.04, which has no passt.
- Back to your distribution's package: remove the `.sources` or `.repo` file, then run
  `sudo apt update` and `sudo apt install --allow-downgrades podman=<version>`, or
  `sudo dnf distro-sync podman`.
- New releases show up here a few minutes after they are published in the tool repository.
- Set up before December 2026, with one file per tool (`podman.sources`, `podman.repo`,
  `netavark.sources` and so on, also from containers-community)? Those repositories are
  gone and apt or dnf report errors for them. Run `install.sh` again, which replaces them,
  or delete them and add the file above. Also remove
  `/etc/apt/keyrings/podman-container-tools-community.asc` if you have it.

## Podman 6

Podman 6 needs netavark and aardvark-dns 2.0 and the configuration of containers-common
0.68. This repository has them, and apt or dnf installs them where your distribution's
are older; without them Podman 6 can't start containers on Debian, Ubuntu and RHEL 9.
Tested weekly with the setup above:

| Distribution | `apt install podman` / `dnf install podman` gives |
|---|---|
| Debian 12, Ubuntu 24.04 | Podman 6, with [runc](#debian-12-and-ubuntu-2404-runc) |
| Debian 13, Ubuntu 26.04 | Podman 6 |
| Fedora 43, 44 | Podman 5, as Fedora's containers-common is 0.67; Podman 6 follows with 0.68 |
| RHEL 9, 10 and rebuilds | Podman 6 |

Followed an earlier version of this page and kept Podman 5? Delete
`/etc/apt/preferences.d/podman`, or the `excludepkgs=podman-6*` line in your `.repo` file,
run `install.sh` and upgrade.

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

## One tool only

To take, say, skopeo from this repository and leave podman, buildah and netavark to your
distribution:

- apt: create `/etc/apt/preferences.d/podman-container-tools-community` before the next
  upgrade:

  ```
  Package: *
  Pin: release o=podman-container-tools-community
  Pin-Priority: 100

  Package: skopeo
  Pin: release o=podman-container-tools-community
  Pin-Priority: 500
  ```

- dnf: add `includepkgs=skopeo` to the `.repo` file.

## Signing key

[`packaging/gpg.asc`](packaging/gpg.asc) is the key that signs the indices and the
packages, fingerprint `59E1 335F 8162 F5DF FE1D 4DA9 7243 E2C2 DA62 80BC`.

Until December 2026 the `.sources` file and `gpg.asc` carried a second key,
`B9D5 3525 D52C 03C8 56ED 38D3 54CB 7EDE 7DE7 72B1`, of the former containers-community
organization. Nothing is signed with it anymore. Run `install.sh` again or download the
`.sources` file again to drop it; with dnf or zypper, `sudo rpm -e gpg-pubkey-7de772b1`
removes it if it was imported.

## Contributing

How the repositories are built: [`CONTRIBUTING.md`](CONTRIBUTING.md).

## License

[Apache-2.0](LICENSE). The packages are covered by the licenses of the upstream projects.
