# Contributing

Thanks for helping out! This repository publishes the APT and RPM repositories for the
community builds of skopeo, buildah and podman. It holds index-building scripts and a
workflow only. Problems with a package itself, such as its contents or dependencies, belong
in the tool's repository:
[skopeo](https://github.com/podman-container-tools-community/skopeo/issues),
[buildah](https://github.com/podman-container-tools-community/buildah/issues) or
[podman](https://github.com/podman-container-tools-community/podman/issues).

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
  in the secrets `GPG_PRIVATE_KEY` and `GPG_PASSPHRASE`, here and in the tool
  repositories. Only runs on `main` sign with it and publish;
  pull requests use a throwaway key.
- Never delete or rename an `apt-<tool>` release or move `rpm/<tool>/` on `gh-pages`:
  users' sources point at them. The setup commands in the tool repositories' `README.md`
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
  [buildah](https://github.com/podman-container-tools-community/buildah) and
  [podman](https://github.com/podman-container-tools-community/podman). Those repositories
  build, sign and release the packages; this one only indices them.

### Layout

```
hack/build.sh                  builds the APT index and the RPM repository of every tool
hack/smoke-test.sh             installs the newest and the oldest release from the new indices
packaging/gpg.asc              public key of the packages and indices (authoritative copy)
packaging/site/                static files of the Pages site (index.html)
.github/workflows/publish.yaml schedule, main and pull requests: build, test, publish
.github/workflows/lint.yaml    pull requests: super-linter
.github/linters/               actionlint and zizmor configuration for super-linter
renovate.json                  action updates
```

### How it works

- **Release list.** `hack/build.sh` reads the published releases with a `vX.Y.Z` tag of
  each tool from the GitHub API, with their `.deb` and `.rpm` assets.
- **APT.** For every release, `apt-ftparchive packages` writes the stanzas of its two
  `.deb` files, with `Filename` rewritten to `<tool>/releases/download/<tag>/<file>.deb`.
  The index is the stanzas of all releases. The tool releases carry no apt index of
  their own. apt reads it
  as a flat repository with URI `https://github.com/<owner>/` and suite
  `distribution/releases/download/apt-<tool>/`. In a flat repository, `Filename` is
  relative to the URI, not to the suite, so apt fetches the tool's release asset. The
  `Release` file's `Suite` is set to the suite path; without it apt warns about a
  conflicting distribution. The index goes to the release `apt-<tool>` of this
  repository, because only github.com can serve both the index and, through the same
  URI, the packages. GitHub Pages cannot redirect.
- **RPM.** For every release, `createrepo_c --baseurl <release download URL>` writes the
  metadata of its two RPMs, with `xml:base` on each package. `mergerepo_c --all` merges
  them into `rpm/<tool>/repodata` and keeps `xml:base`. dnf 4 and dnf 5 download from
  `xml:base`; zypper ignores it (tested on openSUSE Tumbleweed), so openSUSE is not
  supported. `repomd.xml.asc` is the detached signature for `repo_gpgcheck`.
  The `.repo` file sets `priority=10` (dnf's default is 99): RHEL and its rebuilds ship
  skopeo with epoch 3 and, on EL10, podman with epoch 7, above ours, so without it dnf
  keeps or installs the distribution's package.
- **State.** The `gh-pages` branch is both the site and the state: `state/<tool>.txt`
  lists the release assets (tag, name, asset ID) the tool's indices were built from,
  `rpm/<tool>/releases/<tag>/` keeps the metadata of each release and
  `apt/<tool>/<tag>.Packages` the stanzas of each release. A run downloads only the
  packages of new releases and skips a tool whose list did not change. A re-uploaded asset gets
  a new ID and so triggers a rebuild. Deleting `gh-pages` makes the next run rebuild
  everything; that downloads every package once, about 12 GB.
- **Order.** `publish.yaml` uploads the APT index before it pushes `gh-pages`. If the
  upload fails, the state stays old and the next run tries again. `Packages` goes up
  before `InRelease`, so apt does not see hashes of files that are not there yet. There
  is still a short window in which `InRelease` is old and `Packages` new, and an
  `apt update` then fails until the next try. GitHub releases have no atomic multi-file
  upload.
- **Signing.** The key in `packaging/gpg.asc` (secrets `GPG_PRIVATE_KEY` and
  `GPG_PASSPHRASE`), the same one the tool repositories sign their packages with. Pull requests sign with a throwaway key made in the run, so the
  signing and verification steps run too; nothing is published.
- **Tests.** `hack/smoke-test.sh` runs a local server that serves the new site and the new
  APT index under the paths of the real hosts and redirects everything else to
  github.com. Debian and Fedora containers install the newest release, then the oldest
  one, from the real release assets.

### Build and test locally

Needs `apt-ftparchive` (apt-utils), `createrepo_c`, `mergerepo_c`, `jq`, `gpg` and Docker.

```sh
mkdir site
TOOLS=skopeo hack/build.sh site apt                      # unsigned
GPG_FINGERPRINT=<fingerprint> TOOLS=skopeo hack/build.sh site apt  # signed with a local key
hack/smoke-test.sh site apt <public key of that key> skopeo
```

Without `GITHUB_TOKEN`, the GitHub API allows 60 requests an hour, enough for a few runs.

## Code of Conduct

Everyone taking part is expected to follow our
[Code of Conduct](https://github.com/podman-container-tools-community/.github/blob/main/CODE_OF_CONDUCT.md).
