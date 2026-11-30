# distribution

APT and RPM repositories for the community builds of
[skopeo](https://github.com/podman-container-tools-community/skopeo),
[buildah](https://github.com/podman-container-tools-community/buildah) and
[podman](https://github.com/podman-container-tools-community/podman).

Every release stays installable: the repositories list all published releases, not only
the newest one. The packages are not copied here. Each index entry points at the `.deb` or
`.rpm` file of the tool's own GitHub release, so what you install is the same file the
release lists in its signed `checksums.txt`.

Each tool has its own repository, so adding the one for skopeo does not replace the
distribution's podman.

## Quick install

Debian 12+, Ubuntu 22.04+:

```sh
curl -fsSL https://podman-container-tools-community.github.io/distribution/apt/podman.sources |
  sudo tee /etc/apt/sources.list.d/podman.sources
sudo apt update && sudo apt install podman
```

Fedora, RHEL, CentOS Stream, AlmaLinux, Rocky Linux:

```sh
sudo curl -fsSL -o /etc/yum.repos.d/podman.repo \
  https://podman-container-tools-community.github.io/distribution/rpm/podman.repo
sudo dnf install podman
```

Replace `podman` with `skopeo` or `buildah` for the other tools. The sections below cover
older releases, switching back and openSUSE.

## apt (Debian, Ubuntu)

Needs apt 2.3.10 or newer (Debian 12, Ubuntu 22.04 and later) for the key inside the
`.sources` file, and `ca-certificates`, because the packages come from github.com over
HTTPS. For skopeo; use `buildah` or `podman` in place of `skopeo` for the others:

```sh
curl -fsSL https://podman-container-tools-community.github.io/distribution/apt/skopeo.sources |
  sudo tee /etc/apt/sources.list.d/skopeo.sources
sudo apt update
sudo apt install skopeo
```

An older release: `apt list -a skopeo` shows all versions,
`sudo apt install --allow-downgrades skopeo=<version>` installs one, and
`sudo apt-mark hold skopeo` keeps it.

Back to the distribution's package: remove `/etc/apt/sources.list.d/skopeo.sources`, run
`sudo apt update`, then `sudo apt install --allow-downgrades skopeo=<version>` with the
version `apt list -a skopeo` shows for the distribution.

The index is a flat repository in the assets of this repository's `apt-<tool>` release.
Its URI is `https://github.com/podman-container-tools-community/`, so that the paths in
the index lead to the packages in the tool's releases.

## dnf (Fedora, RHEL, CentOS Stream, AlmaLinux, Rocky Linux)

```sh
sudo curl -fsSL -o /etc/yum.repos.d/skopeo.repo \
  https://podman-container-tools-community.github.io/distribution/rpm/skopeo.repo
sudo dnf install skopeo
```

An older release: `dnf list --showduplicates skopeo` shows all versions,
`sudo dnf install skopeo-<version>` installs one.

Back to the distribution's package: remove `/etc/yum.repos.d/skopeo.repo` and run
`sudo dnf distro-sync skopeo`.

The repository metadata is on GitHub Pages; every package entry carries the download URL
of the tool's release (`xml:base`).

**openSUSE:** zypper ignores `xml:base` and looks for the packages on GitHub Pages, so
this repository does not work with zypper. Install a single `.rpm` instead, see below.

## A single rpm without a repository (openSUSE and others)

Download the `.rpm` for your architecture from the tool's release
([skopeo](https://github.com/podman-container-tools-community/skopeo/releases),
[buildah](https://github.com/podman-container-tools-community/buildah/releases),
[podman](https://github.com/podman-container-tools-community/podman/releases)), check its
signature (`dnf install` and `zypper install` do not check local files) and install it:

```sh
sudo rpm --import https://podman-container-tools-community.github.io/distribution/gpg.asc
rpm -K skopeo-1.25.2-1.x86_64.rpm
sudo zypper install ./skopeo-1.25.2-1.x86_64.rpm   # or: sudo dnf install ./skopeo-1.25.2-1.x86_64.rpm
```

`rpm -K` has to report `signatures OK`. Nothing updates a package installed this way;
install the next release the same way. On openSUSE, the packages need
`libcontainers-common`, which they accept from the next release of each tool on; older
releases require `containers-common`, which openSUSE does not have.

## Packages

| Tool | Epoch | Depends on | Notes |
|------|-------|------------|-------|
| skopeo | 2 | `containers-common` | |
| buildah | 3 (Fedora: 2) | `containers-common`, `netavark` | Not installable on Ubuntu 22.04, which has no netavark. Upstream's COPR builds (epoch 102) win over these. |
| podman | 6 (Fedora: 5) | `containers-common`, `conmon`, `crun` or `runc`, `netavark`, `passt` | Podman 6 needs netavark 2.0 and containers-common 0.68: on Debian 13 (netavark 1.x) install Podman 5, `sudo apt install podman=6:5.8.11`. Replaces `podman-remote` (and `podmansh` on Fedora). |

`containers-common` stands for the package that owns `/etc/containers` (`policy.json`,
`registries.conf`): `golang-github-containers-common` on Debian and Ubuntu,
`containers-common` on Fedora and RHEL, `libcontainers-common` on openSUSE. It is a
dependency, not a recommendation, because the tools fail without `policy.json`.

The epochs sort above the distributions' own packages, so `apt upgrade` and
`dnf upgrade` keep a tool on these builds once its repository is added. The runtime
helpers come from the distribution; when they are too old for a release, apt and dnf
refuse to install it, and an older release still works.

## Signatures

One GPG key signs the apt index (`InRelease`, `Release.gpg`), the RPM metadata
(`repomd.xml.asc`) and the `.deb` and `.rpm` packages of the tool releases. This
repository is its authoritative source:
[`packaging/gpg.asc`](packaging/gpg.asc), also at
`https://podman-container-tools-community.github.io/distribution/gpg.asc`, fingerprint
`59E1 335F 8162 F5DF FE1D 4DA9 7243 E2C2 DA62 80BC`. The `.sources` file carries the key;
the `.repo` file points dnf at it.

## How it is updated

[`publish.yaml`](.github/workflows/publish.yaml) runs every two hours and after every
change to `main`. It lists the published releases of the three tool repositories and
rebuilds the indices of each tool with new or changed releases. New releases therefore
show up within about two hours after the tool repository publishes them. Details are in
[`CONTRIBUTING.md`](CONTRIBUTING.md#how-it-works).

## License

[Apache-2.0](LICENSE). The packages are covered by the licenses of the upstream projects.
