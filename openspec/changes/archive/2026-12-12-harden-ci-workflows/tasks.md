# Tasks

## 1. The scan task, its config and its tests

- [x] 1.1 Add the tests: `.tasks/workflows-scan-test.sh` and its fixture trees under `.tasks/workflows-scan/testdata/`, and add the two patterns `.tasks/workflows-scan-test.sh` and `.tasks/workflows-scan/testdata/**` to `repo.commands.test_files` of `i2c.yaml`. The tests cover the scenarios "An action pinned by a tag is refused", "A checkout that keeps its credential is refused", "An expression in a run script is refused", "The docs-kit workflow at a release tag is accepted", "A workflow of another repository at a tag is still refused", "The config holds no other exception", "No workflow carries an ignore comment", "A token step with no permission is refused", "A token step with an owner and no repository is refused", "The downloaded archive matches the pin", "The downloaded archive does not match the pin", "The scanner on PATH is another version" and "The required job installs the scanner and runs the scanner tests". Verify: the script runs each case and prints one line for it.
- [x] 1.2 `Taskfile.yml`: add the pin `ZIZMOR_VERSION` and `ZIZMOR_SHA256`, and the tasks `workflows:scan:install`, `workflows:scan` and `workflows:scan:test`, as the design gives them. Verify: `task workflows:scan:install DIR=<folder>` leaves `<folder>/zizmor`, and `<folder>/zizmor --version` prints the pinned version.
- [x] 1.3 `.github/zizmor.yml`: add the config with the one exception and its reason in a comment. Verify: the cases of the exception and of the config content pass.
- [x] 1.4 `.github/workflows/ci.yml`: after the step "Verify the docs-kit pins agree", add the step that installs the scanner and puts its folder on the path, and the step that runs `task workflows:scan:test`. Verify: `task cascade:wiring:check` passes.
- [x] 1.5 Docs: add `references/workflow-scan.md`, the three tasks to the Commands table of `AGENTS.md`, and the row of `CONTEXT.md`, as the Docs section of the design lists them.
- [x] 1.6 Gates: `task check`, `task workflows:scan:test`, `task cascade:wiring:check`, `task check:commit` and `task vet` pass.

## 2. The lines of the CI and publish jobs

- [x] 2.1 Extend the tests in `.tasks/workflows-scan-test.sh`. They cover the scenarios "No run script of the repository holds an expression", "The registry logins read the token and the user from the environment", "Every checkout of the repository drops its credential" and "Both install steps name the same exact version". Verify: the script runs each new case and prints one line for it.
- [x] 2.2 `.github/workflows/release.yml`: set `persist-credentials: false` on the checkout of `publish-cue`; move the token and the user of "Login to GHCR" and the version of "Publish CUE module" into the `env` of their steps; name the repository as `"${GITHUB_REPOSITORY}"` in "Trigger required CI on the release PR". Verify: the cases of the run scripts, the logins and the checkouts pass for this file.
- [x] 2.3 `.github/workflows/branch-publish.yml`: set `persist-credentials: false` on the checkout, move the token and the user of "Login to GHCR" into the `env` of the step, and name the Task version `3.55.0`. Verify: the cases pass for this file.
- [x] 2.4 `.github/workflows/ci.yml`: set `persist-credentials: false` on the checkout, and name the Task version `3.55.0`. Verify: `task cascade:wiring:check` passes.
- [x] 2.5 Check the state of the scan: `task workflows:scan` on the repository reports one finding, the audit `github-app` in `release.yml`, and no other.
- [x] 2.6 Gates: `task check`, `task workflows:scan:test`, `task cascade:wiring:check`, `task check:commit` and `task vet` pass.

## 3. The release token, and the scan of the repository

- [x] 3.1 Extend the tests in `.tasks/workflows-scan-test.sh`. They cover the scenarios "The token step names its repository and its two permissions", "The repository has no finding", "The required job scans the repository" and "The check task runs the scanner tests and the scan". Verify: the script runs each new case and prints one line for it.
- [x] 3.2 `.github/workflows/release.yml`: add `owner`, `repositories`, `permission-contents: write` and `permission-pull-requests: write` to the `with` of the release token step, as the design gives them. Verify: the case of the token step passes, and `task workflows:scan` passes on the repository.
- [x] 3.3 `.github/workflows/ci.yml`: after the step that runs `task workflows:scan:test`, add the step that runs `task workflows:scan`. Verify: `task cascade:wiring:check` passes.
- [x] 3.4 `Taskfile.yml`: the `check` task runs `workflows:scan:test` and `workflows:scan` after `check:base`, and its description names them. Verify: the case of the check task passes.
- [x] 3.5 Docs: bring the lines on `task check` and `task check:base` in `AGENTS.md`, `README.md` and `docs/publishing.md` in line with the new `check` task, as the Docs section of the design lists them.
- [x] 3.6 Gates: `task workflows:scan`, `task workflows:scan:test`, `task cascade:wiring:check` and `task check` pass.
