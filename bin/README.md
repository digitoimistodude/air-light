# bin

Scripts for working on air-light itself. Each script's own header says how to run it.

* `newtheme.sh` starts a new client project from air-light. The `-laragon`, `-popos` and `-wsl` variants are the same for those environments, and `tasks/` holds the steps they share.
* `release.sh` releases a new air-light version and builds the wordpress.org zip.
* `theme-check.php` runs Theme Check on the package, called by `release.sh`.
* `readme.sh` rewrites a project README from its code with Claude Code, using `readme-prompt.md`.
