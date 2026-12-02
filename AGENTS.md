# AGENTS.md

This repository publishes the APT and RPM repositories for the community builds of
skopeo, buildah and podman. It holds a workflow and the static files of the site only.

Humans and agents follow the same rules. Read [`CONTRIBUTING.md`](CONTRIBUTING.md) before
making any change and follow it, in particular:

- [Rules](CONTRIBUTING.md#rules)
- [AI guidance](CONTRIBUTING.md#ai-guidance)
- [How it works](CONTRIBUTING.md#how-it-works)
- [Build and test locally](CONTRIBUTING.md#build-and-test-locally)

## Agent-specific notes

- Ask for clarification only when the intended change, or its effect on published
  indices and signing, cannot be inferred from the request and the repository.
- When build, test or workflow behaviour changes, update `CONTRIBUTING.md`, not this
  file and not `README.md`.
- Do not add yourself as a co-author or add any assisted-by, co-developed-by or similar
  trailer to commits.
- Leave the commit message and replies to review comments to the human author, and
  remind them to disclose AI use in the pull request description.
