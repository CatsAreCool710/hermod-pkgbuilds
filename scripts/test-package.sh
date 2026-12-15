#!/bin/bash
# Builds, checks and installs packages, as the update workflow does before
# it commits a change, in a clean Arch Linux system made for it:
#
#   scripts/test-package.sh FOLDER...
#
# For each folder: makepkg builds the package (installing what it needs),
# namcap checks the PKGBUILD and the package and must report no errors,
# pacman installs it, every program it installs must find all its
# libraries (ldd) and the terminal ones must start (--version), and then
# pacman removes it again, so the next package can conflict with it. For a
# -bin package, the aarch64 downloads are fetched and checked against their
# pinned checksums too; they are not run here.
#
# Run as root, it runs makepkg as BUILD_USER (default: builder), who needs
# sudo for pacman. Needs namcap. Changes the system it runs on: use a
# container.
set -euo pipefail
cd "$(dirname "$0")/.."

as_builder() {
    if [ "$(id -u)" = 0 ]; then
        sudo -u "${BUILD_USER:-builder}" "$@"
    else
        "$@"
    fi
}
as_root() {
    if [ "$(id -u)" = 0 ]; then
        "$@"
    else
        sudo "$@"
    fi
}

work=$(mktemp -d)
chmod 755 "$work"
trap 'rm -rf "$work"' EXIT
sed -e 's/^CARCH=.*/CARCH="aarch64"/' -e 's/^CHOST=.*/CHOST="aarch64-unknown-linux-gnu"/' \
    /etc/makepkg.conf >"$work/aarch64.conf"

# namcap's errors, without the ones that are not about the package.
namcap_errors() {
    namcap "$@" | tee /dev/stderr | grep ' E: ' || true
}

for folder in "$@"; do
    folder=${folder%/}
    echo "::group::$folder"
    name=$(sed -n 's/^pkgname=//p' "$folder/PKGBUILD")

    # Fresh each time: nothing from a build before.
    rm -rf "${folder:?}/src" "${folder:?}/pkg"
    rm -f "$folder"/*.pkg.tar.*
    (cd "$folder" && as_builder makepkg --syncdeps --noconfirm --cleanbuild)

    package=$(find "$folder" -maxdepth 1 -name "$name-*.pkg.tar.zst" ! -name '*-debug-*' | head -1)
    errors=$(namcap_errors "$folder/PKGBUILD"; namcap_errors "$package")
    if [ -n "$errors" ]; then
        echo "test-package: namcap found errors in $folder." >&2
        exit 1
    fi

    as_root pacman -U --noconfirm "$package"
    files=$(pacman -Qlq "$name")
    missing=0
    while read -r file; do
        [ -f "$file" ] && [ -x "$file" ] || continue
        if ldd "$file" | grep 'not found'; then
            echo "test-package: $file is missing libraries." >&2
            missing=1
        fi
    done < <(grep '^/usr/bin/.' <<<"$files")
    [ "$missing" = 0 ] || exit 1
    for program in hermod-server hermod-cli hermod-tui; do
        if grep -qx "/usr/bin/$program" <<<"$files"; then
            "$program" --version
        fi
    done
    as_root pacman -Rns --noconfirm "$name"

    if grep -q '^source_aarch64=' "$folder/PKGBUILD"; then
        (cd "$folder" && as_builder makepkg --verifysource --config "$work/aarch64.conf")
    fi
    echo "::endgroup::"
done
