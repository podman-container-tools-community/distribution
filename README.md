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
  Podman 6 needs netavark 2.0; see [Podman 5 on older distributions](#podman-5-on-older-distributions).
  buildah and podman don't install on Ubuntu 22.04, which has no netavark.
- Back to your distribution's package: remove the `.sources` or `.repo` file, then run
  `sudo apt update` and `sudo apt install --allow-downgrades podman=<version>`, or
  `sudo dnf distro-sync podman`.
- New releases show up here a few minutes after they are published in the tool repository.
- Set up before December 2026? The apt setup changed: replace
  `/etc/apt/sources.list.d/podman.sources` with the file above and remove
  `/etc/apt/keyrings/podman-container-tools-community.asc`. The old one no longer gets
  new releases. `.repo` files keep working.

## Podman 5 on older distributions

Podman 6 needs netavark 2.0 and the configuration files of containers-common 0.68. Most
distributions still ship older versions:

| Distribution | netavark | `apt install podman` / `dnf install podman` | Do this |
|---|---|---|---|
| Debian 12 | 1.4 | fails ("held broken packages") | pin Podman 5 with apt |
| Debian 13 | 1.14 | fails | pin Podman 5 with apt |
| Ubuntu 24.04 | 1.4 | fails | pin Podman 5 with apt |
| Ubuntu 26.04 | 1.16 | fails | pin Podman 5 with apt |
| Fedora 43, 44 | 1.17 | installs Podman 5 by itself | nothing |
| RHEL 9 and rebuilds | 1.17 | installs Podman 6, which can't use this netavark | exclude Podman 6 with dnf |
| RHEL 10 and rebuilds | 2.1 | installs Podman 6 | nothing |

Podman 5 keeps getting patch releases (5.8.x) here, so the fix is not to install one fixed
version but to tell the package manager to stay on 5.x. Updates within 5.x then keep
coming with every `apt upgrade` or `dnf upgrade`.

### apt (Debian, Ubuntu)

Create `/etc/apt/preferences.d/podman` before `sudo apt install podman`:

```sh
sudo tee /etc/apt/preferences.d/podman <<'EOF'
Package: podman
Pin: version 6:5.*
Pin-Priority: 1001
EOF
```

What the lines mean:

- `Package: podman`: the rule applies to the podman package only.
- `Pin: version 6:5.*`: it matches every podman version that starts with `5.` (the `6:`
  in front is the packages' epoch, which `apt list -a podman` also shows).
- `Pin-Priority: 1001`: apt prefers these versions over all others, including newer
  ones, so it picks the newest 5.x and never offers 6.x.

Check it with `apt-cache policy podman`: the candidate is the newest 5.x. Once your
distribution has netavark 2.0, delete the file and `sudo apt upgrade` moves to Podman 6.

### dnf (RHEL 9, AlmaLinux 9, Rocky Linux 9, CentOS Stream 9)

These have netavark 1.17 with epoch 3, which dnf counts as newer than the 2.0 that
Podman 6 requires, so dnf installs Podman 6 anyway. Exclude Podman 6 from this
repository after adding it:

```sh
sudo dnf config-manager --save \
  --setopt='podman-container-tools-community-podman.excludepkgs=podman-6*'
sudo dnf install podman
```

This adds `excludepkgs=podman-6*` to `/etc/yum.repos.d/podman.repo`, so dnf only sees the
5.x packages. Remove that line to get Podman 6.

## Signing key

One key signs the repositories and the packages:
[`packaging/gpg.asc`](packaging/gpg.asc), fingerprint
`59E1 335F 8162 F5DF FE1D 4DA9 7243 E2C2 DA62 80BC`.

## Contributing

How the repositories are built: [`CONTRIBUTING.md`](CONTRIBUTING.md).

## License

[Apache-2.0](LICENSE). The packages are covered by the licenses of the upstream projects.
