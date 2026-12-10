#!/usr/bin/env bash
# Check a wordpress.org zip the way the theme uploader does, before anyone uploads it.
#
#   bin/verify-package.sh <zip> <version> [--wporg]
#
# --wporg also requires the version to be higher than the one live on wordpress.org.
set -euo pipefail

ZIP=${1:?Usage: verify-package.sh <zip> <version> [--wporg]}
VERSION=${2:?Usage: verify-package.sh <zip> <version> [--wporg]}
WPORG=${3:-}
SLUG=air-light
REQUIRED="style.css index.php functions.php readme.txt screenshot.png"
DEV_FILES="package.json package-lock.json composer.json composer.lock phpcs.xml parcel.config.js CLAUDE.md README.md node_modules vendor bin build"

errors=0
problem() { printf '\033[1;31m  x %s\033[0m\n' "$*" >&2; errors=$((errors + 1)); }

[ -f "$ZIP" ] || { problem "$ZIP does not exist"; exit 1; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
unzip -q "$ZIP" -d "$tmp"

# One top-level folder named after the slug, nothing beside it
top=$(ls -A "$tmp")
[ "$top" = "$SLUG" ] || problem "zip must contain only $SLUG/, found: $(echo "$top" | tr '\n' ' ')"
root="$tmp/$SLUG"
[ -d "$root" ] || exit 1

# The uploader refuses hidden files at any depth
hidden=$(cd "$root" && find . -name '.*' ! -name . | sed 's|^\./||')
[ -z "$hidden" ] || problem "hidden files: $(echo "$hidden" | tr '\n' ' ')"

for f in $DEV_FILES; do
  [ ! -e "$root/$f" ] || problem "dev file in package: $f"
done

links=$(cd "$root" && find . -type l | sed 's|^\./||')
[ -z "$links" ] || problem "symlinks: $(echo "$links" | tr '\n' ' ')"

for f in $REQUIRED; do
  [ -s "$root/$f" ] || problem "missing or empty: $f"
done

style=$(sed -n 's/^Version: *//p' "$root/style.css" 2>/dev/null || true)
stable=$(sed -n 's/^Stable tag: *//p' "$root/readme.txt" 2>/dev/null || true)
constant=$(sed -n "s/.*'AIR_LIGHT_VERSION', '\([^']*\)'.*/\1/p" "$root/functions.php" 2>/dev/null || true)
[ "$style" = "$VERSION" ] || problem "style.css Version is '$style', expected $VERSION"
[ "$stable" = "$VERSION" ] || problem "readme.txt Stable tag is '$stable', expected $VERSION"
[ "$constant" = "$VERSION" ] || problem "AIR_LIGHT_VERSION is '$constant', expected $VERSION"

if [ "$WPORG" = --wporg ]; then
  live=$(curl -fsS "https://api.wordpress.org/themes/info/1.2/?action=theme_information&request%5Bslug%5D=$SLUG" \
    | sed -n 's/.*"version":"\([^"]*\)".*/\1/p') || true
  if [ -z "$live" ]; then
    problem "could not read the live version from wordpress.org"
  elif [ "$(printf '%s\n%s\n' "$live" "$VERSION" | sort -V | tail -1)" != "$VERSION" ] || [ "$live" = "$VERSION" ]; then
    problem "wordpress.org already has $live, $VERSION is not higher"
  fi
fi

[ "$errors" = 0 ] || { printf '\033[1;31m%s problem(s) in %s\033[0m\n' "$errors" "$ZIP" >&2; exit 1; }
echo "Package OK: $ZIP ($VERSION)"
