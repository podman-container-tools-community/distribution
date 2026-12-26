# Contributing

Thanks for helping out! This repository publishes the APT and RPM repositories for the
community builds of skopeo, buildah, podman, netavark, aardvark-dns and containers-common,
as one repository. It holds a workflow and the static files
of the site only; [release-pkg-index](https://github.com/jkroepke/release-pkg-index)
builds the indices. Problems with a package itself, such as its contents or dependencies, belong
in the tool's repository:
[skopeo](https://github.com/podman-container-tools-community/skopeo/issues),
[buildah](https://github.com/podman-container-tools-community/buildah/issues),
[podman](https://github.com/podman-container-tools-community/podman/issues),
[netavark](https://github.com/podman-container-tools-community/netavark/issues),
[aardvark-dns](https://github.com/podman-container-tools-community/aardvark-dns/issues) or
[containers-common](https://github.com/podman-container-tools-community/containers-common/issues).

## Reporting a problem

- **apt or dnf cannot find, verify or download a package**: open an
  [issue](https://github.com/podman-container-tools-community/distribution/issues/new/choose)
  here. Include your distribution and version, the `.sources` or `.repo` file you use and
  the full output of `apt update` or `dnf makecache`.
- **A security issue**: don't open a public issue; follow the
  [security policy](https://github.com/podman-container-tools-community/.github/blob/main/SECURITY.md).

## Making a change

1. For anything larger than a small fix, open an issue first.
2. Sign off every commit (`git commit -s`) to certify the
   [Developer Certificate of Origin](https://developercertificate.org/).
3. Open a pull request. Say what you changed, why, how you tested it, and whether you
   used AI tools (see [AI guidance](#ai-guidance)).

Every pull request builds all indices with a throwaway key and installs each tool from
them. [Build and test locally](#build-and-test-locally) has the commands.

## Rules

- Work through pull requests; never push to `main`. Sign off every commit
  (`git commit -s`) for the DCO.
- Never store a package here: not in Git, not on GitHub Pages, not in a release. Index
  entries point at the tool releases' assets. GitHub Pages allows 1 GB per site and
  about 100 GB of traffic per month; all releases together are about 12 GB.
- Pin everything. Actions by commit SHA with a version comment. Renovate runs on Fridays
  (Europe/Berlin) with a 7-day minimum release age and automerges everything but major
  updates.
- Runners are `ubuntu-26.04`.
- `packaging/gpg.asc` is the authoritative public key; the tool repositories sign their
  packages with the same key and link here instead of keeping a copy. The private key is
  in the organization secrets `GPG_PRIVATE_KEY` and `GPG_PASSPHRASE`. Only runs on
  `main` sign with it and publish; pull requests use a throwaway key. Keep it the
  only key in the file: apt and dnf trust every key there for every package.
- Never rename or move `apt/packages/`, `apt/packages.sources`, `rpm/packages/` or
  `rpm/packages.repo` on `gh-pages`: users' sources point at them. (The per-tool
  repositories were replaced by this one in December 2026; `install.sh` removes their
  files.) The setup commands in the tool repositories' `README.md`
  point here; keep them in sync when URLs change.
- Keep `README.md` user-facing. Everything for contributors, the rules as well as how
  the indices are built and tested, belongs in this file. `AGENTS.md` only points here
  and adds notes for coding agents; don't repeat these rules there.

## AI guidance

Using AI tools to help write your pull request is acceptable, but as the author you are
responsible for understanding every change. If you used AI tools to prepare your pull
request, disclose it in the description. Something like "This PR was written in part with
the assistance of generative AI" is enough.

Listing an AI tool as co-author, co-signing commits with an AI tool, or adding an
`Assisted-by`, `Co-developed-by` or similar trailer is not allowed. The `Signed-off-by`
line is yours: it certifies the DCO.

The commit message and the pull request description are how you tell maintainers and
other contributors why a change is made. Don't let AI write the commit message: it tends
to become a wall of text with code-level details that misses the original motivation. A
pull request with such a description is not reviewed until that is fixed.

Don't leave the first review of AI-generated changes to the reviewers. Review and test
them yourself before you open the pull request. Reviewers may ask about AI-assisted code,
and if you can't explain why a change was made, the pull request is closed.

Answer review comments yourself, without AI tools. Reviewers want to talk with you, not
with generated replies. If you don't engage with the reviewers directly, the pull request
is closed.

## Development

### What this repository is

- The APT and RPM repositories for the releases of
  [skopeo](https://github.com/podman-container-tools-community/skopeo),
  [buildah](https://github.com/podman-container-tools-community/buildah),
  [podman](https://github.com/podman-container-tools-community/podman),
  [netavark](https://github.com/podman-container-tools-community/netavark),
  [aardvark-dns](https://github.com/podman-container-tools-community/aardvark-dns) and
  [containers-common](https://github.com/podman-container-tools-community/containers-common).
  Those repositories
  build, sign and release the packages; this one only indices them.

### Layout

```
.github/workflows/publish.yaml tool releases, schedule, main and pull requests: build, test, publish
.github/actions/index/         the release-pkg-index call that both jobs of publish.yaml share
.github/workflows/install.yaml weekly and pull requests changing install.sh: install podman
.github/workflows/lint.yaml    pull requests: super-linter
.github/linters/               actionlint and zizmor configuration for super-linter
packaging/gpg.asc              public key of the packages and indices (authoritative copy)
packaging/site/                static files of the Pages site (index.html, install.sh)
renovate.json                  action updates
```

### How it works

`publish.yaml` runs the action
[jkroepke/release-pkg-index](https://github.com/jkroepke/release-pkg-index); its `README.md`
describes the layout of the site and how apt and dnf find the packages. In short:

- **Triggers.** The `release.yaml` of each tool repository starts `publish.yaml` here
  (`workflow_dispatch` on `main`) right after it publishes a release, with a token of the
  organization's GitHub App, so new packages are in the indices within minutes. The
  schedule (every two hours, which GitHub runs about once a day) is the fallback for a
  failed dispatch. Runs don't overlap: GitHub keeps one waiting run and cancels older
  waiting ones, which is fine because every run builds the indices of all releases.
- **Release list.** The published releases with a `vX.Y.Z` tag of each tool, with their
  `.deb` and `.rpm` assets. All tools go into one repository, `packages` (input `name`
  of release-pkg-index).
- **APT.** One flat repository under `apt/packages/` on GitHub Pages. Its
  `Filename` entries are relative to `https://github.com/podman-container-tools-community/`.
  `apt/packages.sources` uses apt's `mirror+` method: `apt/packages/mirrors.txt` lists Pages
  for the index files and github.com for the packages, so apt downloads each `.deb` from
  the tool's release. The `.sources` file carries the key inline (apt 2.3 or newer).
- **RPM.** `rpm/packages/` holds the merged metadata; every package carries an `xml:base`
  of its release download URL, which dnf 4 and dnf 5 follow. `rpm/packages.repo` refers to
  a mirror list that points at a snapshot of one build's metadata and signature. The
  `.repo` file sets `priority=10` (dnf's default is 99): RHEL and its rebuilds ship
  skopeo with epoch 3 and, on EL10, podman with epoch 7, above ours, so without it dnf
  keeps or installs the distribution's package.
- **zypper** ignores `xml:base`, gets a 404 on Pages and takes the mirror list's second
  entry, `https://github.com/podman-container-tools-community/`, which leads to the same
  release download. Tested on openSUSE Leap 15.6 and Tumbleweed. Releases before the
  dependency `(containers-common or libcontainers-common)` don't install on openSUSE,
  so the smoke test doesn't run zypper yet; add `docker.io/opensuse/tumbleweed` to
  `smoke-test-rpm-images` once every tool has such a release.
- **State.** The `gh-pages` branch is both the site and the state: `state/packages.txt`
  lists the release assets the indices were built from, and per-release caches
  keep the metadata of each release. A run downloads only the packages of new or changed
  releases and skips a tool whose releases did not change. `force` drops the caches and
  downloads every package once, about 12 GB.
- **Publishing.** The action commits to `gh-pages` through the GitHub API, so the commits
  are signed by GitHub. Index files are named by their hash and the last three builds
  stay, so a client that gets a cached file from GitHub Pages never sees a mismatched
  index.
- **Signing.** The key in `packaging/gpg.asc` (secrets `GPG_PRIVATE_KEY` and
  `GPG_PASSPHRASE`), the same one the tool repositories sign their packages with. Pull
  requests sign with a throwaway key made in the run, so the signing and verification
  steps run too; nothing is published, and the secrets are not passed to the action.
- **Package checks.** A package gets into the index only if that key signed it
  (`verify-package-signatures`) and if it has the name of the repository whose release
  carries it (the names in `repositories`). Everything else is left out with a warning
  in the run. When nothing of a tool is left in a format, the run fails and the published
  site stays as it is. A new package name needs an entry there.
- **Two jobs.** `publish` runs for pull requests with a token that can only read;
  `pages` runs on `main` with `contents: write` and the key. Both call
  `.github/actions/index`, so a pull request tests what `main` publishes. Change the
  inputs of release-pkg-index there, not in the workflow.
- **Tests.** Before publishing, the action installs the newest installable and the oldest
  release of every rebuilt tool in Debian 13 and Fedora 43 containers, from the new
  indices served locally and the real release assets.
- **install.sh** adds the one repository, removes the per-tool `.sources` and `.repo`
  files of earlier setups (ours and containers-community's, only if they point at one of
  the two Pages sites) and a second `.repo` file that defines our repository, and makes
  runc the runtime where crun is too old. With dnf it asks
  for the distribution's netavark first and excludes netavark and aardvark-dns from our
  repository where that is 2.0 or newer. dnf and zypper refresh, and import the key for,
  our repository only. `install.yaml` runs it in a container per distribution against
  the live repositories, checks the podman major version that apt or dnf picks, starts
  containers on a bridge network and runs a buildah container. Its `upgrade` job starts from the
  distribution's podman and runs the same containers after `apt upgrade` (the distribution's
  podman on our netavark) and after `apt full-upgrade`. When a distribution moves on (new crun or
  containers-common), adjust the runc case in `install.sh`, the matrix and the table in
  `README.md` together.

### Build and test locally

Clone [release-pkg-index](https://github.com/jkroepke/release-pkg-index) and follow its
`CONTRIBUTING.md`; `scripts/build.sh` and `scripts/smoke-test.sh` take the repositories
in `REPOSITORIES`, for example:

```sh
mkdir site
GITHUB_REPOSITORY=podman-container-tools-community/distribution \
  REPOSITORIES="podman-container-tools-community/skopeo podman-container-tools-community/netavark" \
  NAME=packages MIN_VERSION=v1.25.0 \
  FORMATS="apt rpm" RPM_PRIORITY=10 PUBLIC_KEY=packaging/gpg.asc \
  ../release-pkg-index/scripts/build.sh site
GITHUB_REPOSITORY=podman-container-tools-community/distribution NAME=packages \
  ../release-pkg-index/scripts/smoke-test.sh site packages
```

Without `GPG_FINGERPRINT` the indices are unsigned, and apt and dnf refuse them; set it
to a local key and use a public key file that holds it and `packaging/gpg.asc`. Without
`GITHUB_TOKEN`, the GitHub API allows 60 requests an hour.

## Code of Conduct

Everyone taking part is expected to follow our
[Code of Conduct](https://github.com/podman-container-tools-community/.github/blob/main/CODE_OF_CONDUCT.md).
