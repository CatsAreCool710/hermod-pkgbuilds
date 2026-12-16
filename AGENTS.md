# Notes for AI coding agents: Hermod packages for Arch Linux

Read [README.md](README.md) first.

- Each folder is one package. The `-git` packages build the newest dev
  commit, the plain ones the newest stable source, and the `-bin` and
  `-dev-bin` ones the released downloads.
- `scripts/check.sh` runs what the lint CI runs (gitleaks, shellcheck,
  actionlint, `.SRCINFO` against its `PKGBUILD`, namcap);
  `scripts/test-package.sh FOLDER` builds, checks and installs a package
  in a clean Arch Linux system, as the update workflow does.
  `scripts/update.sh` moves versions and checksums; CI runs it, so do not
  edit checksums by hand.
- Regenerate `.SRCINFO` with `makepkg --printsrcinfo` whenever a
  `PKGBUILD` changes.
- Every package builds for x86_64 and aarch64.
- Names in examples: `example.org`, `hermod.test` and other reserved names.
  Never real domains or personal details.
- Conventional Commits; never bypass the hooks (`--no-verify`). Commit on
  `main`; do not push unless the maintainer asks.
