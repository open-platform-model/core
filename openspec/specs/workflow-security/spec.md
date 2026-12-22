# workflow-security Specification

## Purpose
What core's GitHub Actions workflows may hold and when: the release App key only in a job of the `release` Environment, which admits `main` and `v1`, an explicit least-privilege `permissions:` in every workflow, no Actions cache where something is published, no write token for bot-pushed heads, code-owner review for the release machinery, and Dependabot for third-party actions only.

## Requirements

### Requirement: Every workflow declares least-privilege token permissions

Every workflow file under `.github/workflows/` MUST declare a top-level `permissions:` block that grants nothing (`{}`), and every job MUST declare its own `permissions:` naming only the scopes its steps use. No workflow SHALL depend on the repository's default `GITHUB_TOKEN` permissions, so the default can be read-only without breaking a job.

#### Scenario: The required CI job runs with a read-only token

- **WHEN** a pull request runs `ci.yml`'s "Validate schema" job
- **THEN** its token holds `contents: read` and nothing else, whatever the repository default is

#### Scenario: The release workflow grants write per job

- **WHEN** `release.yml` runs
- **THEN** only `publish-cue` and `publish-docs` hold `packages: write`, only `release-please` holds `actions: write`, and no job holds `contents: write` or `pull-requests: write`

#### Scenario: A job added without permissions gets none

- **WHEN** a new job without a `permissions:` block is added to a core workflow
- **THEN** it inherits the workflow's empty block and its token can read nothing, so the missing grant shows up as a failing step rather than a silent write token

### Requirement: A publishing workflow uses no Actions cache

A workflow that publishes an artifact (`release.yml`, `branch-publish.yml`, `docs.yml`) MUST NOT restore or save a GitHub Actions cache: no `actions/cache`, no `cache:` input on a setup action that would enable one, and no `type=gha` build cache. Setup actions that keep only the runner's local tool cache are allowed.

#### Scenario: The publishing workflows hold no cache step

- **WHEN** a reviewer searches `release.yml`, `branch-publish.yml` and `docs.yml` for `actions/cache`, a `cache:` input and `type=gha`
- **THEN** there is no hit

#### Scenario: A cache added to a publish job is a deviation

- **WHEN** a change adds `actions/cache` to `publish-cue`
- **THEN** it contradicts this requirement and needs its own change to this spec first

### Requirement: Bot-pushed heads never run with a write token

`branch-publish.yml`, which runs the branch's own Taskfile with `packages: write`, MUST NOT run for the bot-pushed heads `release-please--**`, `deps/cascade` and `dependabot/**`. Every other non-`main` branch still publishes its `-dev` tag.

#### Scenario: A release PR update publishes no dev tag

- **WHEN** the release App pushes `release-please--branches--main--components--core`
- **THEN** "Branch publish" does not run

#### Scenario: A feature branch still publishes its dev tag

- **WHEN** a maintainer pushes `feat/some-change`
- **THEN** "Branch publish" runs and publishes `opmodel.dev/core` at the branch's `-dev` version

### Requirement: The release machinery has code owners

`.github/CODEOWNERS` MUST name code owners for `/.github/`, `/.tasks/`, `/Taskfile*.yml`, `/release-please-config.json` and `/.release-please-manifest.json`, so the `main` ruleset's code-owner review covers every file that decides what a release runs or with which credentials. It SHALL name only paths that exist in core.

#### Scenario: A workflow edit asks for a code owner

- **WHEN** a pull request changes `.github/workflows/release.yml`
- **THEN** GitHub requests a review from the code owners listed for `/.github/`

#### Scenario: A schema-only edit asks for no code owner

- **WHEN** a pull request changes only `src/*.cue` and `SPEC.md`
- **THEN** CODEOWNERS requests no review

### Requirement: Dependabot moves third-party actions and never the OPM pins

`.github/dependabot.yml` MUST keep the `github-actions` ecosystem up to date, MUST wait seven days after an action release before proposing it (`cooldown: {default-days: 7}`), and MUST ignore `open-platform-model/docs-kit*` and `open-platform-model/.github*`, whose references move only through their own pin PRs.

#### Scenario: A third-party action release opens a bump

- **WHEN** `actions/checkout` publishes a new release and seven days have passed
- **THEN** Dependabot opens a `ci`-prefixed PR moving its SHA pin

#### Scenario: A cascade pin is not bumped by Dependabot

- **WHEN** `.github` `main` moves past the SHA core pins for `cascade-notify`
- **THEN** Dependabot opens no PR for it; the pin moves only through a `ci(deps)` pin PR

#### Scenario: A fresh action release waits out the cooldown

- **WHEN** a third-party action publishes a release today
- **THEN** Dependabot proposes no bump to it for seven days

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

### Requirement: The release App key is read only by a job of main or v1 in the release Environment

A job that reads `secrets.RELEASE_APP_PRIVATE_KEY` MUST declare `environment: release`, and no other job SHALL declare that Environment. The `release` Environment admits only `main` and `v1`, so the key is never available to a run on any other ref. In core the only such job is `release.yml`'s `release-please`.

#### Scenario: The release-please job mints the App token on main

- **WHEN** a push to `main` runs `release.yml`
- **THEN** the `release-please` job runs in the `release` Environment and mints the release App token from `secrets.RELEASE_APP_PRIVATE_KEY`

#### Scenario: A branch workflow cannot read the release key

- **WHEN** a workflow run on a branch other than `main` and `v1` declares `environment: release` to read the key
- **THEN** GitHub refuses to start the job, because the Environment's branch policy admits only `main` and `v1`

#### Scenario: A job that does not mint the token holds no release Environment

- **WHEN** a reviewer reads `release.yml`
- **THEN** `release-line`, `publish-cue`, `publish-docs` and `notify-downstream` declare no `environment: release`
