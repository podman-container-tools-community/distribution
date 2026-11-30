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
# Add the signing key:
sudo apt update
sudo apt install ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://podman-container-tools-community.github.io/distribution/gpg.asc \
  -o /etc/apt/keyrings/podman-container-tools-community.asc
sudo chmod a+r /etc/apt/keyrings/podman-container-tools-community.asc

# Add the repository to apt sources:
sudo tee /etc/apt/sources.list.d/podman.sources <<EOF
Types: deb
URIs: https://github.com/podman-container-tools-community/
Suites: distribution/releases/download/apt-podman/
Signed-By: /etc/apt/keyrings/podman-container-tools-community.asc
EOF

sudo apt update
sudo apt install podman
```

An older release: `apt list -a podman` shows all versions,
`sudo apt install --allow-downgrades podman=<version>` installs one.

## Fedora

```sh
sudo dnf config-manager addrepo \
  --from-repofile=https://podman-container-tools-community.github.io/distribution/rpm/podman.repo
sudo dnf install podman
```

## RHEL, CentOS Stream, AlmaLinux and Rocky Linux

```sh
sudo dnf -y install dnf-plugins-core
sudo dnf config-manager \
  --add-repo https://podman-container-tools-community.github.io/distribution/rpm/podman.repo
sudo dnf install podman
```

An older release: `dnf list --showduplicates podman` shows all versions,
`sudo dnf install podman-<version>` installs one.

## openSUSE and other rpm distributions

zypper cannot use the repository. Download the `.rpm` for your architecture from the
tool's release ([skopeo](https://github.com/podman-container-tools-community/skopeo/releases),
[buildah](https://github.com/podman-container-tools-community/buildah/releases),
[podman](https://github.com/podman-container-tools-community/podman/releases)), check it
and install it:

```sh
sudo rpm --import https://podman-container-tools-community.github.io/distribution/gpg.asc
rpm -K podman-<version>.x86_64.rpm   # has to report "signatures OK"
sudo zypper install ./podman-<version>.x86_64.rpm
```

Nothing updates a package installed this way. On openSUSE this works from the next
release of each tool on; older releases require `containers-common`, which openSUSE does
not have.

## Good to know

- The packages carry an epoch (skopeo 2, buildah 3, podman 6; on Fedora buildah 2,
  podman 5), so they stay ahead of your distribution's own packages on upgrades.
- Runtime helpers such as `netavark`, `conmon` and `passt` come from your distribution.
  Podman 6 needs netavark 2.0; on Debian 13 install Podman 5:
  `sudo apt install podman=6:5.8.11`. buildah and podman don't install on Ubuntu 22.04,
  which has no netavark.
- Back to your distribution's package: remove the `.sources` or `.repo` file, then run
  `sudo apt update` and `sudo apt install --allow-downgrades podman=<version>`, or
  `sudo dnf distro-sync podman`.
- New releases show up here within about two hours.

## Signing key

One key signs the repositories and the packages:
[`packaging/gpg.asc`](packaging/gpg.asc), fingerprint
`59E1 335F 8162 F5DF FE1D 4DA9 7243 E2C2 DA62 80BC`.

## Contributing

How the repositories are built: [`CONTRIBUTING.md`](CONTRIBUTING.md).

## License

[Apache-2.0](LICENSE). The packages are covered by the licenses of the upstream projects.
