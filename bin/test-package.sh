#!/usr/bin/env bash
# Build the package, then plant each thing the wordpress.org uploader rejects and
# check that bin/verify-package.sh refuses it.
set -euo pipefail

cd "$(dirname "$0")/.."
bin/release.sh zip >/dev/null
version=$(sed -n 's/^Version: *//p' style.css)
good="build/air-light-$version.zip"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failures=0

# Rezip the good package after running $2 inside its air-light/ folder, expect verify to refuse it
expect_reject() {
  local name=$1 change=$2 dir="$work/$1"
  mkdir -p "$dir"
  unzip -q "$good" -d "$dir"
  (cd "$dir/air-light" && eval "$change")
  (cd "$dir" && zip -qry bad.zip air-light)
  if bin/verify-package.sh "$dir/bad.zip" "$version" >/dev/null 2>&1; then
    echo "FAIL: accepted $name"
    failures=$((failures + 1))
  else
    echo "ok:   rejects $name"
  fi
}

if bin/verify-package.sh "$good" "$version" >/dev/null; then
  echo "ok:   accepts the built package"
else
  echo "FAIL: refuses the built package"
  failures=$((failures + 1))
fi

expect_reject "nested .gitkeep" "touch template-parts/.gitkeep"
expect_reject "root dotfile" "touch .prettierrc"
expect_reject "hidden folder" "mkdir .claude && touch .claude/settings.local.json"
expect_reject "package.json" "touch package.json"
expect_reject "node_modules" "mkdir node_modules"
expect_reject "symlink" "ln -s style.css link.css"
expect_reject "missing screenshot" "rm screenshot.png"
expect_reject "old style.css version" "perl -pi -e 's/^Version: .*/Version: 10.1.1/' style.css"
expect_reject "old readme stable tag" "perl -pi -e 's/^Stable tag: .*/Stable tag: 10.1.1/' readme.txt"
expect_reject "old version constant" "perl -pi -e \"s/'AIR_LIGHT_VERSION', '[^']*'/'AIR_LIGHT_VERSION', '10.1.1'/\" functions.php"
expect_reject "wrong top folder" "cd .. && mv air-light air-light-master && mkdir air-light && mv air-light-master air-light/"

[ "$failures" = 0 ] || { echo "$failures check(s) failed"; exit 1; }
echo "All package checks pass"
