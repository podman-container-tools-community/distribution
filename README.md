# distribution

APT and RPM repositories for the community builds of
[skopeo](https://github.com/podman-container-tools-community/skopeo),
[buildah](https://github.com/podman-container-tools-community/buildah) and
[podman](https://github.com/podman-container-tools-community/podman). Every release
stays installable, not only the newest one.

Each tool has its own repository. The examples install podman; use `skopeo` or `buildah`
in place of `podman` for the others.

## Debian and Ubuntu

Debian 12, Ubuntu 22.04 and later:

```sh
sudo apt update
sudo apt install ca-certificates curl
curl -fsSL https://podman-container-tools-community.github.io/distribution/apt/podman.sources |
  sudo tee /etc/apt/sources.list.d/podman.sources
sudo apt update
sudo apt install podman
```

The `.sources` file carries the signing key. apt reads the index from GitHub Pages and
downloads the packages from the tool's GitHub releases.

An older release: `apt list -a podman` shows all versions,
`sudo apt install --allow-downgrades podman=<version>` installs one.

## RHEL, CentOS Stream, AlmaLinux and Rocky Linux

```sh
sudo dnf -y install dnf-plugins-core
sudo dnf config-manager \
  --add-repo https://podman-container-tools-community.github.io/distribution/rpm/podman.repo
sudo dnf install podman
```

## Fedora

```sh
sudo dnf config-manager addrepo \
  --from-repofile=https://podman-container-tools-community.github.io/distribution/rpm/podman.repo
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
  the packages' epoch, with dnf and zypper through the repository's `priority=10`.
- Runtime helpers such as `netavark`, `conmon` and `passt` come from your distribution.
  Podman 6 needs netavark 2.0; on Debian 13 install Podman 5:
  `sudo apt install podman=6:5.8.11`. buildah and podman don't install on Ubuntu 22.04,
  which has no netavark.
- Back to your distribution's package: remove the `.sources` or `.repo` file, then run
  `sudo apt update` and `sudo apt install --allow-downgrades podman=<version>`, or
  `sudo dnf distro-sync podman`.
- New releases show up here a few minutes after they are published in the tool repository.
- Set up before December 2026? The apt setup changed: replace
  `/etc/apt/sources.list.d/podman.sources` with the file above and remove
  `/etc/apt/keyrings/podman-container-tools-community.asc`. The old one no longer gets
  new releases. `.repo` files keep working.

## Signing key

One key signs the repositories and the packages:
[`packaging/gpg.asc`](packaging/gpg.asc), fingerprint
`59E1 335F 8162 F5DF FE1D 4DA9 7243 E2C2 DA62 80BC`.

## Contributing

How the repositories are built: [`CONTRIBUTING.md`](CONTRIBUTING.md).

## License

[Apache-2.0](LICENSE). The packages are covered by the licenses of the upstream projects.
