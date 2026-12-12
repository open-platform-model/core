# Spec Delta

## ADDED Requirements

### Requirement: The workflow scanner runs in the required job of every pull request and a finding fails it

`task workflows:scan` SHALL scan the workflows and the Dependabot config of a tree with the workflow scanner, offline, and SHALL fail on any finding. The required "Validate schema" job SHALL run it on the repository on every pull request and every push to `main`, after the scanner tests. `task check` SHALL run both, and `task check:base` SHALL run neither.

Source: the hardening pass before 1.0.0, tracker issue 38 of the org `.github` repository.

#### Scenario: An action pinned by a tag is refused

- **WHEN** `task workflows:scan` scans a tree whose workflow uses `actions/checkout` at a tag
- **THEN** the task fails, and its output names the audit `unpinned-uses` and the workflow file

#### Scenario: A checkout that keeps its credential is refused

- **WHEN** `task workflows:scan` scans a tree whose workflow holds a checkout step without `persist-credentials: false`
- **THEN** the task fails, and its output names the audit `artipacked` and the workflow file

#### Scenario: An expression in a run script is refused

- **WHEN** `task workflows:scan` scans a tree whose workflow holds `${{ github.actor }}` in the script of a `run:` step
- **THEN** the task fails, and its output names the audit `template-injection` and the workflow file

#### Scenario: The repository has no finding

- **WHEN** `task workflows:scan` scans the repository
- **THEN** the task passes

#### Scenario: The required job installs the scanner and runs the scanner tests

- **WHEN** the `ci` job of `.github/workflows/ci.yml` is read
- **THEN** after the step "Verify the cascade wiring" it holds a step that runs `task workflows:scan:install` and, after that step, a step that runs `task workflows:scan:test`

#### Scenario: The required job scans the repository

- **WHEN** the `ci` job of `.github/workflows/ci.yml` is read
- **THEN** after the step that runs `task workflows:scan:test` it holds a step that runs `task workflows:scan`

#### Scenario: The check task runs the scanner tests and the scan

- **WHEN** `Taskfile.yml` is read
- **THEN** the `check` task runs the tasks `workflows:scan:test` and `workflows:scan`, and the `check:base` and `check:commit` tasks run neither

### Requirement: The workflow scanner is pinned in Taskfile.yml and checked before it runs

`Taskfile.yml` SHALL hold the one pin of the workflow scanner: its exact version, and the sha256 of its release archive for linux amd64. `task workflows:scan:install` SHALL download that archive and SHALL refuse it, before it extracts anything, when its sha256 differs from the pin. `task workflows:scan` SHALL refuse to scan when the scanner on `PATH` is not the pinned version.

Source: the hardening pass before 1.0.0, tracker issue 38 of the org `.github` repository.

#### Scenario: The downloaded archive matches the pin

- **WHEN** `task workflows:scan:install` gets an archive whose sha256 equals the pin
- **THEN** the task passes, and the target folder holds the scanner binary

#### Scenario: The downloaded archive does not match the pin

- **WHEN** `task workflows:scan:install` gets an archive whose sha256 differs from the pin
- **THEN** the task fails, and the target folder holds no scanner binary

#### Scenario: The scanner on PATH is another version

- **WHEN** `task workflows:scan` runs and the scanner on `PATH` reports another version than the pin
- **THEN** the task fails before it scans, and its message names `task workflows:scan:install`

### Requirement: Every scanner exception stands in one config file with its reason

`.github/zizmor.yml` SHALL hold every exception of the workflow scanner, each with its reason in a comment, and no workflow SHALL carry an ignore comment of the scanner. It SHALL hold exactly one: a `uses:` of `open-platform-model/docs-kit` may name a ref that is not a commit SHA.

Source: the owner's decision of 2026-12-11 on the docs-kit pin; the requirement "The docs-kit release is pinned once per form and the forms agree" of `docs-bundle`.

#### Scenario: The docs-kit workflow at a release tag is accepted

- **WHEN** `task workflows:scan` scans a tree whose workflow calls `open-platform-model/docs-kit/.github/workflows/publish.yml` at a release tag
- **THEN** the task passes

#### Scenario: A workflow of another repository at a tag is still refused

- **WHEN** `task workflows:scan` scans a tree whose workflow calls a reusable workflow of a repository other than `open-platform-model/docs-kit` at a tag
- **THEN** the task fails, and its output names the audit `unpinned-uses`

#### Scenario: The config holds no other exception

- **WHEN** `.github/zizmor.yml` is read
- **THEN** its rules are the pin policy `ref-pin` for `open-platform-model/docs-kit/*`, and nothing else

#### Scenario: No workflow carries an ignore comment

- **WHEN** the files under `.github/workflows/` are searched for `zizmor: ignore`
- **THEN** no line matches

### Requirement: The release App token is limited to this repository and to two permissions

The step of `release.yml` that makes the release App token MUST name the owner, this one repository, and exactly two permissions, `contents: write` and `pull-requests: write`. The token SHALL hold no other permission of the App and SHALL reach no other repository. The `GITHUB_TOKEN` grants of the job stay as the requirement on least-privilege permissions gives them.

Source: the hardening pass before 1.0.0, tracker issue 38 of the org `.github` repository.

#### Scenario: The token step names its repository and its two permissions

- **WHEN** the step of the `release-please` job of `.github/workflows/release.yml` that uses `actions/create-github-app-token` is read
- **THEN** its `with` holds `owner: ${{ github.repository_owner }}`, `repositories: ${{ github.event.repository.name }}`, `permission-contents: write` and `permission-pull-requests: write`, and no other key that starts with `permission-`

#### Scenario: A token step with no permission is refused

- **WHEN** `task workflows:scan` scans a tree whose workflow makes an App token with no `permission-` input
- **THEN** the task fails, and its output names the audit `github-app` and the workflow file

#### Scenario: A token step with an owner and no repository is refused

- **WHEN** `task workflows:scan` scans a tree whose workflow makes an App token with an `owner` input, a `permission-` input and no `repositories` input
- **THEN** the task fails, and its output names the audit `github-app` and the workflow file

### Requirement: No run script of a workflow holds a GitHub expression

No `run:` script of a file under `.github/workflows/` SHALL hold a `${{ }}` expression. A script that needs such a value MUST read it as a shell variable from the `env:` of its own step, or from a variable that the runner sets. This holds for a secret, a context value and a job output alike.

Source: the hardening pass before 1.0.0, tracker issue 38 of the org `.github` repository.

#### Scenario: No run script of the repository holds an expression

- **WHEN** every `run:` script of every file under `.github/workflows/` is read
- **THEN** none holds the text `${{`

#### Scenario: The registry logins read the token and the user from the environment

- **WHEN** the steps named "Login to GHCR" of `release.yml` and `branch-publish.yml` are read
- **THEN** each holds the registry token and the registry user in its `env:`, and its script names them only as shell variables

### Requirement: No checkout keeps its credential

Every step of a file under `.github/workflows/` that uses `actions/checkout` MUST set `persist-credentials: false`, so that no later step of the job finds the token of the job in the git config of the clone.

Source: the hardening pass before 1.0.0, tracker issue 38 of the org `.github` repository.

#### Scenario: Every checkout of the repository drops its credential

- **WHEN** every step of every file under `.github/workflows/` that uses `actions/checkout` is read
- **THEN** each holds `persist-credentials: false` in its `with`

### Requirement: Task is installed at one exact version

Every step of a file under `.github/workflows/` that installs Task MUST name one exact version of the form `MAJOR.MINOR.PATCH`, and every such step SHALL name the same version. A range such as `3.x` MUST NOT be used.

Source: the hardening pass before 1.0.0, tracker issue 38 of the org `.github` repository.

#### Scenario: Both install steps name the same exact version

- **WHEN** the steps of `ci.yml` and `branch-publish.yml` that use `go-task/setup-task` are read
- **THEN** each holds a `version` of the form `MAJOR.MINOR.PATCH`, and the two versions are equal
