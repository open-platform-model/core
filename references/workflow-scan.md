# Workflow scan

Covers the workflow scan: what it checks, how to install the scanner, what a red scan step means, how an exception is added, and how the scanner or the Task version is moved.

The workflow scan runs the workflow scanner zizmor over `.github/workflows/` and `.github/dependabot.yml` of a tree, offline, with no token. Any finding fails the task. `task workflows:scan` scans the repository, or the tree that `DIR=<tree>` names. A tree inside the repository is scanned under the config of the repository. In a git checkout, such as a clone or the checkout of CI, a scan of the repository does not read the fixture trees; in a copy of the tree with no git, such as an unpacked archive, it reads them and reports their findings. `task workflows:scan:test` tests the scan, the install task, `.github/zizmor.yml` and the workflow files; it runs offline on the fixture trees under `.tasks/workflows-scan/testdata/`, and it needs the pinned scanner on `PATH` and the mikefarah `yq` v4.

The scanner is pinned once, in `Taskfile.yml`: `ZIZMOR_VERSION` and `ZIZMOR_SHA256`, the sha256 of the release archive for linux amd64. `task workflows:scan` refuses to scan when the scanner on `PATH` is another version, and its message names the install task.

## Install the scanner

`task workflows:scan:install DIR=<folder>` downloads the pinned release archive for linux amd64 (it needs the network), refuses it when its sha256 is not the pin (nothing is extracted), and leaves `<folder>/zizmor`. Put that folder on `PATH`. The required "Validate schema" job installs the scanner into `$RUNNER_TEMP/zizmor` and runs `task workflows:scan:test` after its wiring and pin checks, then `task workflows:scan` on the repository in a step named "Scan the workflows". `task check` runs the scanner tests and the scan after `task check:base` and the openspec check, so a machine that runs `task check` needs the pinned scanner on `PATH`; `task check:base` and `task check:commit` run neither, and the branch publish job (which runs `task check:base`) installs no scanner. On another platform, install the pinned version your own way; the scan only needs `zizmor --version` to print `zizmor <ZIZMOR_VERSION>`.

## A red scan step

A red "Scan the workflows" step means the scanner found a problem in the repository's own workflows: the scan prints each finding with its audit and line. A red "Workflow scanner tests" step means a test case failed: its line starts with `FAIL` and names the case. The cases are the scan on fixture trees (an action at a tag, a checkout that keeps its credential, an expression in a run script, a workflow of another repository at a tag, a token step with no permission, a token step with an owner and no repository, the docs-kit exception), the scan of the repository itself, the scanner on `PATH` of another version, the install task with a stand-in for the download, the config file, the ignore comments, the rules that hold for every workflow file of the repository (no expression in a run script, the registry logins read from the environment, every checkout drops its credential, both install steps name the same exact version), the inputs of the release token step of `release.yml` (its repository and its two permissions), the steps of `ci.yml`, and the `check` task. A red "Install the pinned workflow scanner" step means the download failed or the archive did not match the pin: run the job again, and when the sha256 fails twice, treat the release file as suspect and do not move the pin to match it.

A finding prints its audit in square brackets (`[unpinned-uses]`, `[artipacked]`, `[template-injection]`, `[github-app]`) and the file with its line. Fix the workflow; do not add a `zizmor: ignore` comment, because a test refuses it.

## Add an exception

An exception is a line in `.github/zizmor.yml` with its reason in a comment above it, and a delta of the requirement on scanner exceptions in the OpenSpec change that adds it. The config holds one exception: the docs-kit `publish.yml` stays pinned by release tag (`open-platform-model/docs-kit/*: ref-pin`), because the signing certificate of a docs bundle names the workflow at that ref. A test holds the config to exactly that one exception, so a new line also needs that test changed in the same change.

## Move the scanner or the Task version

To move the scanner, change `ZIZMOR_VERSION` and `ZIZMOR_SHA256` together in `Taskfile.yml`; take the sha256 of `zizmor-x86_64-unknown-linux-gnu.tar.gz` from the release page, and run `task workflows:scan:install DIR=<folder>` to prove it. A new scanner version can report new findings: fix them in the same change. The Task version that `go-task/setup-task` installs moves in the same way, as one change that edits every step that installs Task to the same exact `MAJOR.MINOR.PATCH`.
