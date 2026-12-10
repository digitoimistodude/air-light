---
name: release
description: Release a new air-light version to GitHub and build the wordpress.org zip. Use when asked to release, ship or publish air-light.
---

# Release air-light

`bin/release.sh` does the work. Your part is the changelog, the version and the commit subject.

1. `git checkout master && git pull --ff-only`. Stop if the tree is not clean.
2. Compare `git log <last tag>..HEAD` with `[Unreleased]` in CHANGELOG.md. Add a bullet for any change that is missing, in the format CLAUDE.md gives. Commit that on its own with a Linear ref.
3. Pick the version by real semver: patch for fixes, minor for new capability, major for breaking changes (renamed PHP/JS APIs, removed mixins, restructured assets). Tell the user which one and why in one line.
4. Write the commit subject: what the release does, never "Release x.y.z", under 50 characters, ending with the Linear refs, e.g. `Ship release tooling, Ref: DEV-123`. The commit-msg hook refuses a subject without a ref.
5. Run `bin/release.sh <patch|minor|major> "<subject>" --yes`. It bumps the version files, builds, lints, packages, runs Theme Check on the package, commits, tags, pushes and creates the GitHub release with the zip.
6. If a step fails, fix the cause and run it again. Theme Check REQUIRED errors and `verify-package.sh` problems are real: fix the theme or the packaging, never the check. `bin/release.sh package` reruns the package and Theme Check alone.
7. Report the version, the GitHub release URL and the zip path. Uploading the zip at https://wordpress.org/themes/upload/ is the user's step, there is no API for it.
