#!/usr/bin/env bash
# Release air-light to GitHub and build the wordpress.org zip.
#
#   bin/release.sh zip                                  Build and verify build/air-light-<version>.zip
#   bin/release.sh package                              Same, plus Theme Check and a version higher than wordpress.org
#   bin/release.sh patch|minor|major "Subject, Ref: X"  Bump, check, package, commit, tag, push, GitHub release
#                                                       Add --yes to skip the confirmation before publishing
#
# WP_ROOT points to the WordPress install that has Theme Check active (default: three levels up).
set -euo pipefail

THEME_DIR=$(cd "$(dirname "$0")/.." && pwd)
WP_ROOT=${WP_ROOT:-$(cd "$THEME_DIR/../../.." && pwd)}
BUILD_DIR="$THEME_DIR/build"
TODAY=$(date +%Y-%m-%d)
MODE=${1:-}
SUBJECT=${2:-}
CONFIRM=${3:-}

cd "$THEME_DIR"

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
fail() { printf '\033[1;31mError: %s\033[0m\n' "$*" >&2; exit 1; }

wp_cli() {
  local bin="$WP_ROOT/vendor/wp-cli/wp-cli/bin/wp"
  [ -x "$bin" ] || bin=wp
  (cd "$WP_ROOT" && "$bin" "$@")
}

current_version() {
  sed -n 's/^Version: *//p' style.css
}

next_version() {
  local major minor patch
  IFS=. read -r major minor patch <<< "$(current_version)"
  case "$MODE" in
    major) echo "$((major + 1)).0.0" ;;
    minor) echo "$major.$((minor + 1)).0" ;;
    patch) echo "$major.$minor.$((patch + 1))" ;;
  esac
}

preflight() {
  step "Preflight"
  [ -n "$SUBJECT" ] || fail "Give a commit subject, e.g. \"Ship release tooling, Ref: DEV-123\""
  [ "$(git branch --show-current)" = master ] || fail "Not on master"
  [ -z "$(git status --porcelain)" ] || fail "Working tree is not clean"
  git fetch -q origin master
  [ "$(git rev-list --count HEAD..origin/master)" = 0 ] || fail "master is behind origin, pull first"
  [ -n "$(unreleased_notes)" ] || fail "CHANGELOG.md has no [Unreleased] entries"
  gh auth status >/dev/null 2>&1 || fail "gh is not logged in"
}

unreleased_notes() {
  awk '/^### /{ if (found) exit; if (/\[Unreleased\]/) { found=1; next } } found && /^\* /' CHANGELOG.md
}

release_notes() {
  awk -v v="### $1:" 'index($0, v) == 1 { found=1; next } /^### / && found { exit } found && /^\* /' CHANGELOG.md
}

bump_files() {
  local version=$1
  step "Bump $(current_version) -> $version"
  perl -pi -e "s/^Version: .*/Version: $version/; s/^\@version .*/\@version $TODAY/" style.css
  perl -pi -e "s/'AIR_LIGHT_VERSION', '[^']*'/'AIR_LIGHT_VERSION', '$version'/" functions.php
  perl -pi -e "s/^Stable tag: .*/Stable tag: $version/" readme.txt
  perl -pi -e "s/^### \[Unreleased\].*/### $version: $TODAY/" CHANGELOG.md
  npm version "$version" --no-git-tag-version --allow-same-version >/dev/null
}

run_checks() {
  step "Build and lint"
  npm run build
  npm run lint
  npm run lint:styles
  vendor/bin/phpcs -p . --extensions=php --ignore=vendor,node_modules,assets/dist,build --standard=phpcs.xml
  git ls-files -z '*.php' | xargs -0 -n 1 php -l >/dev/null
}

build_package() {
  step "Package"
  rm -rf "$BUILD_DIR"
  mkdir -p "$BUILD_DIR/tracked" "$BUILD_DIR/air-light"

  # Tracked files from the working tree, so an uncommitted version bump is included
  git ls-files -z | rsync -a --from0 --files-from=- . "$BUILD_DIR/tracked/"
  rsync -a --exclude-from=.distignore "$BUILD_DIR/tracked/" "$BUILD_DIR/air-light/"
  cp .wporg/screenshot.png "$BUILD_DIR/air-light/screenshot.png"
  rm -rf "$BUILD_DIR/tracked"

  ZIP="$BUILD_DIR/air-light-$(current_version).zip"
  (cd "$BUILD_DIR" && zip -qrX "$(basename "$ZIP")" air-light)
  bin/verify-package.sh "$ZIP" "$(current_version)" ${1:-}
}

theme_check() {
  step "Theme Check"
  wp_cli plugin is-active theme-check || fail "Theme Check is not active in $WP_ROOT"
  wp_cli eval-file "$THEME_DIR/bin/theme-check.php" "$BUILD_DIR"
}

publish() {
  local version=$1
  step "Commit, tag and publish $version"
  git add style.css functions.php readme.txt CHANGELOG.md package.json package-lock.json assets/dist
  git commit -q -m "$SUBJECT"
  git tag "$version"
  git push -q origin master
  git push -q origin "$version"
  gh release create "$version" "$ZIP" --title "$version" --notes "$(release_notes "$version")"
}

case "$MODE" in
  zip)
    build_package
    ;;
  package)
    build_package --wporg
    theme_check
    ;;
  patch|minor|major)
    preflight
    version=$(next_version)
    bump_files "$version"
    run_checks
    build_package --wporg
    theme_check
    git --no-pager diff --stat
    answer=y
    [ "$CONFIRM" = --yes ] || read -r -p "Publish $version to GitHub? [y/N] " answer
    [ "$answer" = y ] || fail "Stopped before publishing, changes are left in the working tree"
    publish "$version"
    printf '\nUpload %s at https://wordpress.org/themes/upload/\n' "$ZIP"
    ;;
  *)
    sed -n '2,9p' "$0"
    exit 1
    ;;
esac
