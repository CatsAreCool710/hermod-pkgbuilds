# Hermod packages for Arch Linux

PKGBUILDs for Hermod, a privacy-first push-to-talk app: channels and
contacts, live voice, end-to-end encrypted, on a server you host yourself.
Every package is for x86_64 and for 64-bit ARM (aarch64), such as a
Raspberry Pi 3, 4 or 5 running Arch Linux ARM.

Hermod is very experimental: it has not been released, its encryption has
not had an independent audit, and an update can break what came before.
See the [server](https://github.com/CatsAreCool710/hermod-server) and
[app](https://github.com/CatsAreCool710/hermod-client) repositories.

These packages are not in the AUR yet. Build them from this repository.

## The packages

Each program comes four ways. Install one of the four; they conflict with
each other.

| Folder | What it installs |
|--------|------------------|
| `hermod-server` | The server, built from the source of the newest stable release |
| `hermod-server-git` | The server, built from the newest commit on its dev branch |
| `hermod-server-bin` | The server, the newest stable release's download |
| `hermod-server-dev-bin` | The server, the newest dev pre-release's download |
| `hermod` | The desktop app, built from the source of the newest stable release |
| `hermod-git` | The desktop app, built from the newest commit on its dev branch |
| `hermod-bin` | The desktop app, the newest stable release's download |
| `hermod-dev-bin` | The desktop app, the newest dev pre-release's download |
| `hermod-cli` | The terminal clients, built from the source of the newest stable release |
| `hermod-cli-git` | The terminal clients, built from the newest commit on their dev branch |
| `hermod-cli-bin` | The terminal clients, the newest stable release's download |
| `hermod-cli-dev-bin` | The terminal clients, the newest dev pre-release's download |

The desktop app is the program `hermod`, with a menu entry that opens
`hermod://` links. The terminal clients are `hermod-cli` and
`hermod-tui`, with systemd user units for running Hermod in the
background; they need no desktop. Install either or both.

The dev builds come from every push to the dev branch that passes the
project's checks. They may break. There is no stable release yet, so for
now the stable packages (`hermod-server`, `hermod`, `hermod-cli` and
their `-bin` packages) cannot be built: use the `-dev-bin` or `-git`
packages.

## Installing

You need `git` and `base-devel`:

```sh
sudo pacman -S --needed git base-devel
git clone https://github.com/CatsAreCool710/hermod-pkgbuilds.git
cd hermod-pkgbuilds/hermod-cli-dev-bin
makepkg -si
```

Use the folder of the package you want in place of `hermod-cli-dev-bin`.
`makepkg -si` installs what the build needs, builds the package and
installs it. Read a PKGBUILD before you build it: it runs on your
system.

The packages built from source need Rust (the `rust` or `rustup` package;
with `rustup`, run `rustup default stable` first). Building the desktop
app compiles wxWidgets and takes a while, longer on a Raspberry Pi.

After installing, the server package prints its first steps: set your
domain in `/etc/hermod/hermod.toml`, add yourself as the Owner, start the
service and put nginx in front. Its guide is in
`/usr/share/doc/hermod-server/README.md` and in the server repository's
`docs/install.md`. The terminal clients' package prints how to run Hermod
in the background.

## Updating

```sh
cd hermod-pkgbuilds
git pull
cd hermod-cli-dev-bin
makepkg -si
```

A `-git` package builds the newest commit whenever you run `makepkg`,
without a `git pull`. Only the newest three dev pre-releases stay on
GitHub, so a `-dev-bin` package that has fallen behind may no longer
download: `git pull` first.

## Where the downloads come from

The `-bin` and `-dev-bin` packages install the Linux downloads that the
project's CI builds and attaches to each GitHub release, on GitHub's own
x86_64 and ARM runners. CI signs a build attestation for each download,
which says which repository, workflow and commit made it.

A scheduled workflow here (`.github/workflows/update.yml`) checks every
few hours for new releases. For each new download it first checks the
attestation: made by the project's own CI, from its own repository, on
GitHub's runners, from the branch the channel is published from (`main`
for stable releases, `dev` for dev builds). Only then does it pin the
download's checksum in the PKGBUILD, so `makepkg` refuses anything else.

To check a download yourself, with the GitHub CLI:

```sh
cd hermod-pkgbuilds/hermod-server-dev-bin
makepkg --verifysource
gh attestation verify hermod-server-*-linux-x86_64.tar.gz --repo CatsAreCool710/hermod-server
```

For the app downloads, use `--repo CatsAreCool710/hermod-client`, and
for 64-bit ARM the `aarch64` file.

### What is tested

Before the workflow commits a change, it builds every package that
changed with `makepkg` in a clean Arch Linux container, checks the
PKGBUILD and the package with `namcap`, installs the package, checks that
every program it installs finds all its libraries, starts the terminal
programs (`--version`) and removes it again.

That container is x86_64. There is no official Arch Linux ARM container
image to test the aarch64 packages in, so for aarch64 the workflow checks
only the downloads: their attestations and their checksums. The aarch64
downloads are built the same way as the x86_64 ones, from the same
commit, on GitHub's ARM runners.

## Versions

A stable release's version is the package version as it is: `0.1.0`. A
dev pre-release such as `0.1.0-dev.181` becomes `0.1.0dev181`, since a
package version cannot have a hyphen. pacman sorts it before `0.1.0`, the
release it leads to, and after `0.1.0dev180`. A `-git` package's version
is the version in the source, the number of commits and the commit, such
as `0.1.0.r351.g1943d57`.

## The source packages and the protocol

The server and the apps share the protocol through a git submodule,
which GitHub's own source tarballs leave out. So the source packages
fetch both repositories with git, and `prepare()` points the submodule at
the protocol fetched beside it and checks out the commit the release
pins.

## Contributing

Each folder stands alone, as the AUR needs, so files shared between
packages, such as `hermod-server.install`, are copies; `scripts/check.sh`
checks that they stay the same. After changing a PKGBUILD, write its
`.SRCINFO` again:

```sh
makepkg --printsrcinfo > .SRCINFO
```

Set up the hooks once with `git config core.hooksPath .githooks`. They
check commit messages, which follow
[Conventional Commits](https://www.conventionalcommits.org), and run
`scripts/check.sh` before a push: gitleaks, shellcheck, actionlint,
namcap and the `.SRCINFO` files, with whichever of those tools you have.
CI runs all of them.

| Script | What it does |
|--------|--------------|
| `scripts/check.sh` | The lint checks above |
| `scripts/update.sh` | Moves the packages to the newest releases, as the workflow does |
| `scripts/test-package.sh FOLDER...` | Builds, checks, installs and removes packages; run it in a container |

## License

These PKGBUILDs and scripts are under the [0BSD license](LICENSE). Hermod
itself is under its own licenses: the server AGPL-3.0-or-later, the apps
GPL-3.0-or-later and the protocol MIT or Apache-2.0.
