#!/bin/sh
# Everything the lint CI checks that this system has the tools for:
#
# - secrets anywhere in the history (gitleaks)
# - the scripts, hooks, PKGBUILDs and install files (shellcheck)
# - the workflows (actionlint)
# - each .SRCINFO matches its PKGBUILD (makepkg --printsrcinfo)
# - the PKGBUILDs (namcap)
# - the copies of each install file are the same
#
# A tool that is not installed is skipped with a note, unless
# LINT_REQUIRE=1 (as in CI). The pre-push hook runs this.
set -eu
cd "$(dirname "$0")/.."

missing=0
skip() {
    echo "check: $1 is not installed, so $2 is not checked here (CI checks it)." >&2
    missing=1
}
failed=0
fail() {
    echo "check: $1" >&2
    failed=1
}

if command -v gitleaks >/dev/null 2>&1; then
    gitleaks git . --no-banner --redact --log-level warn || failed=1
else
    skip gitleaks "the history for secrets"
fi

if command -v shellcheck >/dev/null 2>&1; then
    shellcheck scripts/*.sh .githooks/* || failed=1
    # A PKGBUILD's variables are read by makepkg (SC2034), it is given
    # srcdir and pkgdir (SC2154), and a failed cd stops the build (SC2164).
    shellcheck --shell=bash --exclude=SC2034,SC2154,SC2164 ./*/PKGBUILD ./*/*.install || failed=1
else
    skip shellcheck "the scripts and PKGBUILDs"
fi

if command -v actionlint >/dev/null 2>&1; then
    actionlint || failed=1
else
    skip actionlint "the workflows"
fi

if command -v makepkg >/dev/null 2>&1; then
    for pkgbuild in ./*/PKGBUILD; do
        folder=$(dirname "$pkgbuild")
        if ! (cd "$folder" && makepkg --printsrcinfo) | cmp -s - "$folder/.SRCINFO"; then
            fail "$folder/.SRCINFO does not match its PKGBUILD: cd $folder && makepkg --printsrcinfo > .SRCINFO"
        fi
    done
else
    skip makepkg "whether each .SRCINFO matches its PKGBUILD"
fi

if command -v namcap >/dev/null 2>&1; then
    for pkgbuild in ./*/PKGBUILD; do
        out=$(namcap "$pkgbuild")
        if [ -n "$out" ]; then
            echo "$out"
        fi
        if printf '%s\n' "$out" | grep -q ' E: '; then
            fail "namcap found errors in $pkgbuild."
        fi
    done
else
    skip namcap "the PKGBUILDs"
fi

# Each package folder stands alone, as the AUR needs, so the install files
# are copies; they must not drift apart.
for install in hermod-server.install hermod-cli.install; do
    first=""
    for copy in ./*/"$install"; do
        if [ -z "$first" ]; then
            first=$copy
        elif ! cmp -s "$first" "$copy"; then
            fail "$copy differs from $first: the copies of $install must be the same."
        fi
    done
done

if [ "$missing" = 1 ] && [ "${LINT_REQUIRE:-0}" = 1 ]; then
    fail "LINT_REQUIRE=1 and a tool is missing."
fi
exit "$failed"
