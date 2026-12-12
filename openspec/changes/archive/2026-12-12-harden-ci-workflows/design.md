# Design

## Context

See `proposal.md` for the motivation. The state of `main` that shapes the design:

- The first real scanner run on the workflows reports eleven findings (`evidence/01-scanner-run/README.md`): the release App token with no permission named, three GitHub values in run scripts, three checkouts that keep their credential, and four calls of the docs-kit `publish.yml` by tag. All eleven were on the list of the October scan.
- Three weaknesses of that list are not reported at the default level: the repository name in the script that starts CI on the release branch, the token in the two registry login lines, and the Task version `3.x`.
- `main` requires one check, "Validate schema", the job `ci` of `ci.yml`. That job already holds the offline gates as steps: the wiring check, the docs-kit pin check and the others.
- The cascade wiring check allows only pinned actions before its own step in that job, and only `CUE_VERSION` and `CUE_REGISTRY` in the workflow `env` of `release.yml` (the requirements of `release-cascade`).
- `task check:base` runs in the branch publish job, which holds a token that can write packages.
- Core has no written rule on how a CI tool is installed. Its custom is one pin in `Taskfile.yml` (`OPENSPEC_VERSION`) and a checksum before a downloaded tool runs (`opm-docs`).
- The tests of core are CUE: `i2c.yaml` names `task vet` as the test command and `src/pins/**` as the test files. No test reads a workflow file.
- `.github/`, `.tasks/` and the Taskfiles need a code owner review.

This change touches no `src/*.cue` file, no construct of `.tasks/spec-tracked.txt` and no section of `SPEC.md`. No construct is newly tracked, and no definition changes its closedness, its defaults or its required fields.

## Goals / Non-Goals

**Goals:**

- A scan of the repository with the pinned scanner reports nothing, and the required check holds it there.
- The three weaknesses that the scanner does not report are fixed too, each held by a test.
- Every exception stands in one file with its reason.
- The scan runs the same way on a machine and in CI, and its tests run with no network.

**Non-Goals:**

- The `v1` branch. Its release workflow is a later piece of the road to 1.0.0.
- A redesign of branch publishing. It is an accepted flaw with its own tracker issue (open-platform-model/.github issue 36). This change hardens its lines only.
- The stricter levels of the scanner and its audits that need the GitHub API.
- A checksum for the Task download.

## Research & Decisions

### The scanner on today's tree

**Context**: The October list came from a scan by hand. The plan needs the findings of the pinned scanner on today's `main`.
**Explored**: A run at the default level and at the two stricter levels: `evidence/01-scanner-run/README.md`.
**Decision**: The change fixes seven findings and excepts four, the docs-kit tag pins. It also fixes the three weaknesses that only the stricter levels or no level reports.
**Rationale**: The owner asked for every finding of the list. The owner decided that the docs-kit pin stays a tag, and the requirement "The docs-kit release is pinned once per form and the forms agree" of `docs-bundle` says that the ref is never a SHA.

### The proposed edits on a copy of the tree

**Context**: Each slice must end green, so the edits had to be shown together before the plan was written.
**Explored**: The config, every workflow edit, the two tasks and fixture trees on a throwaway copy: `evidence/02-fixed-tree/README.md`.
**Decision**: The edits of this design are the ones of that trial.
**Rationale**: On the copy the scan reports nothing, the wiring check and the docs-kit pin check pass, the install task refuses a wrong archive before it extracts, and a fixture tree inside the repo is scanned only when it is named.

### The release token with two permissions

**Context**: The token step names no permission, so the token holds every permission of the App on every repository of its installation. The scanner refuses a step with no permission, and a step with an owner and no repository.
**Explored**: The README of the token action at the pinned commit, and the release workflow and the releases of `library`: `evidence/04-outside-facts/README.md`.
**Decision**: The step names the owner, this repository, `permission-contents: write` and `permission-pull-requests: write`.
**Rationale**: `library` uses the same action at the same commit, the same App and the same release tool with exactly these inputs, and it cut four releases with them. No release of core has run with the limited token: see Risks.

### The checkout without a credential

**Context**: Two later steps of the CI job run `git fetch origin` on a pull request, and the publish jobs run tasks that call git.
**Explored**: The visibility of the repo and the git calls of the tasks: `evidence/04-outside-facts/README.md`.
**Decision**: All three checkouts set `persist-credentials: false`, with no other change.
**Rationale**: Core is public, so a fetch needs no credential. The publish tasks call git only on the local clone.

### The Task version

**Context**: The range `3.x` takes a new Task release on the day it comes out, also in the branch publish job.
**Explored**: The inputs of the install action at the pinned commit, the releases of Task and the last green CI run on `main`: `evidence/04-outside-facts/README.md`.
**Decision**: Both steps name `3.55.0`.
**Rationale**: It is the version that the range resolves to today, so the merge changes nothing that runs. The install action also takes a checksum. This change does not use it: see Risks.

### The scanner as a new tool

**Context**: zizmor is new to the repo.
**Explored**: The library check and the reader notes: `evidence/03-library-check-zizmor/sheet.md` and `evidence/03-library-check-zizmor/reader.md`.
**Decision**: The change runs the release binary of 1.33.1, checked against a sha256 that `Taskfile.yml` holds.
**Rationale**: The sheet has no flag. The one published advisory of the project is about debug logging with a token, and the scan here runs offline with no token.

## Decisions

Each decision of this change, with its reason and what was not chosen, is in `decisions.md`.

## The form in files

`Taskfile.yml` gains the pin beside `OPENSPEC_VERSION`, and three tasks:

```yaml
vars:
  # The one pin of the workflow scanner: its version, and the sha256 of
  # zizmor-x86_64-unknown-linux-gnu.tar.gz of that release.
  ZIZMOR_VERSION: 1.33.1
  ZIZMOR_SHA256: 3e6a301c7a820a2501915f5a9de8c0486da82bdec7965f068477538a98743d43

tasks:
  workflows:scan:install:
    desc: Download the pinned workflow scanner for linux amd64 into DIR, and refuse an archive whose sha256 is not the pin
    requires:
      vars: [DIR]
    cmds:
      - |
        set -eu
        name=zizmor-x86_64-unknown-linux-gnu.tar.gz
        mkdir -p "{{.DIR}}"
        curl -sSfL --proto '=https' --tlsv1.2 -o "{{.DIR}}/$name" \
          "https://github.com/zizmorcore/zizmor/releases/download/v{{.ZIZMOR_VERSION}}/$name"
        echo "{{.ZIZMOR_SHA256}}  {{.DIR}}/$name" | sha256sum -c -
        tar -xzf "{{.DIR}}/$name" -C "{{.DIR}}" zizmor

  workflows:scan:
    desc: Scan the workflows and the Dependabot config of DIR (default, the repository) with the pinned scanner, offline; any finding fails
    vars:
      DIR: '{{.DIR | default "."}}'
    preconditions:
      - sh: test "$(zizmor --version)" = "zizmor {{.ZIZMOR_VERSION}}"
        msg: "zizmor is not {{.ZIZMOR_VERSION}} on PATH: run `task workflows:scan:install DIR=<a folder on PATH>` (linux amd64), or install that version"
    cmds:
      - zizmor --offline --no-progress "{{.DIR}}"

  workflows:scan:test:
    desc: Test .github/zizmor.yml, the scan and install tasks and the workflow files (offline)
    cmds:
      - bash .tasks/workflows-scan-test.sh
```

The `check` task gains `workflows:scan:test` and `workflows:scan` after `check:base`. `check:base` and `check:commit` stay as they are.

The scanner config, `.github/zizmor.yml`:

```yaml
rules:
  unpinned-uses:
    config:
      policies:
        # docs-kit's publish.yml is pinned by docs-kit release tag, never a
        # SHA: the signing certificate of a docs bundle names the workflow at
        # that ref, and the site trusts only docs-kit's v* tags. The org
        # ruleset tags-immutable refuses a moved or re-created tag. Every
        # other action keeps the default, a full commit SHA.
        "open-platform-model/docs-kit/*": ref-pin
```

The steps of the `ci` job of `ci.yml`, after "Verify the docs-kit pins agree". They MUST stand after "Verify the cascade wiring", because they are `run:` steps:

```yaml
      - name: Install the pinned workflow scanner
        run: |
          task workflows:scan:install DIR="$RUNNER_TEMP/zizmor"
          echo "$RUNNER_TEMP/zizmor" >> "$GITHUB_PATH"

      - name: Workflow scanner tests
        run: task workflows:scan:test

      - name: Scan the workflows
        run: task workflows:scan
```

The release token step of `release.yml` gains four inputs:

```yaml
        with:
          client-id: ${{ vars.RELEASE_APP_CLIENT_ID }}
          private-key: ${{ secrets.RELEASE_APP_PRIVATE_KEY }}
          owner: ${{ github.repository_owner }}
          repositories: ${{ github.event.repository.name }}
          permission-contents: write
          permission-pull-requests: write
```

The registry login, the same in `release.yml` and `branch-publish.yml`:

```yaml
      - name: Login to GHCR
        env:
          REGISTRY_TOKEN: ${{ secrets.GITHUB_TOKEN }}
          REGISTRY_USER: ${{ github.actor }}
        run: echo "${REGISTRY_TOKEN}" | docker login ghcr.io -u "${REGISTRY_USER}" --password-stdin
```

The publish step of `release.yml` reads the version from its `env` (`VERSION: v${{ needs.release-please.outputs.version }}`), and the step that starts CI on the release branch names the repository as `"${GITHUB_REPOSITORY}"`, which the runner sets. Each checkout gains `persist-credentials: false` under its `with`. Each step that installs Task names `version: 3.55.0`. The full draft of the workflow edits is `evidence/02-fixed-tree/proposed-workflows.diff.txt`.

The values MUST stand in the `env` of the step, never in the `env` of the workflow: the wiring check allows only `CUE_VERSION` and `CUE_REGISTRY` there, and a token there would reach every step.

The tests are one shell script, `.tasks/workflows-scan-test.sh`. Its fixture trees stand under `.tasks/workflows-scan/testdata/`, one folder for each case, each with its own `.github/` folder. The script calls the tasks, reads the workflow and config files with `yq` (the mikefarah `yq` version 4 that the wiring check already needs), prints one line for each case, and fails when a case fails. A fixture that makes an App token pins the token action by a commit SHA, so that its only finding is the one of its case.

`i2c.yaml` gains two test file patterns, and its test command stays `task vet`:

```yaml
    test_files:
    - "src/pins/**"
    - ".tasks/workflows-scan-test.sh"
    - ".tasks/workflows-scan/testdata/**"
```

The tests of this change run with `task workflows:scan:test`, not with `task vet`. The tests commit of S1 carries the two new patterns, so the build MUST read the patterns of `i2c.yaml` again after that commit: from then on the script and its fixture trees count as test files and stand under the test lock.

## Risks / Trade-offs

- [No release of core has run with the limited token] → The same inputs work in `library` with the same action, App and release tool. The release job runs on the first push to `main` after the merge. A missing permission fails that job with a clear API error and publishes nothing, and the fix is one more `permission-` line with a delta of the requirement.
- [An exact Task version without a checksum still trusts the release files of the Task project] → The exact version stops a new release from arriving by itself. The install action takes a `checksum` input, which a later change can add for all repos at once.
- [The pin policy accepts any ref of the docs-kit repository, a branch included] → `task docs:pins:check` holds every docs-kit ref to the one release tag of `.opm-docs-version`, in the same required job.
- [An offline scan at the default level does not see an action with a known vulnerability] → Dependabot alerts watch for those. The token and the repository name in a run script, which this level does not report either, are held by the tests of this change.
- [A failed download of the scanner stops the required job] → The download is one file of a GitHub release, and a run can be started again.
- [`task check` needs the pinned scanner on `PATH`] → The message of the task names the install task. The install task covers linux amd64 only; another machine installs that version its own way.
- [The build reads the test file patterns before the first slice] → The line on `i2c.yaml` above tells the build to read them again after the tests commit of S1.
- [The Dependabot pull request 149 edits the line above the new inputs of the token step] → The two edits do not overlap. Whichever lands second merges `main` first.

## Seam map

Settled at Architecture design.

| Part | Its tests go through | Catches | Misses | Outside systems |
| --- | --- | --- | --- | --- |
| The workflow scan | `task workflows:scan`, on fixture trees and on the repository | A rule that stops refusing, an exception that stops holding, a finding in the repository, a scan with a scanner of another version | The audits that need the GitHub API; the stricter levels of the scanner | The scanner: the real binary at the pinned version, with no network |
| The scanner install | `task workflows:scan:install`, with a stand-in for the download | An archive that differs from the pin and is still extracted; a matching archive that leaves no binary | That the real download works, and that the pinned sha256 is the one of the real release | The GitHub release of the scanner: a stand-in for `curl` that hands over a prepared archive |
| The workflow and config files | The files, read as YAML: the files under `.github/workflows/`, `.github/zizmor.yml`, `Taskfile.yml` | A removed or moved scan step, an expression back in a run script, a checkout without the setting, a Task range, a changed input of the token step, another exception in the config, a `check` task without the scan | That GitHub runs the files as written | None |
| What GitHub runs | Not proven by a test | Nothing | That release-please works with the limited token, that the CI job still fetches the base branch after its checkout drops the credential, and that the three scan steps run in the required job: no test of the repo can start a workflow. The pull request of this change shows the CI job and the branch publish in a real run, and the first push to `main` after the merge shows the release job. | GitHub Actions and the release App: the real things, seen only in a run |

Each critical behaviour of the change is caught by a seam. The scan and the config are caught by the workflow scan. The limit of the release token is caught twice: the scanner refuses a step with no permission, and the files row holds the exact inputs. The run scripts, the checkouts and the Task version are caught by the files row. What no seam catches is that a release still works with the limited token, which the last row names.

## Interface sheet

Settled at Program design.

### The workflow scan

- **Names:** `task workflows:scan`, with the optional variable `DIR=<tree>`. `task workflows:scan:test`. The config file `.github/zizmor.yml`. The pin `ZIZMOR_VERSION` in `Taskfile.yml`.
- **What a caller must know:**
  - `DIR` is the tree to scan, by default the repository. The scan reads `.github/workflows/` and `.github/dependabot.yml` of that tree. A tree inside the repository is scanned under the config of the repository, and in a git checkout a scan of the repository does not read it (in a copy with no git, it does).
  - The scan needs the scanner at the pinned version on `PATH`, and no network and no token.
  - Result: the task passes when the scan reports no finding.
  - Error: the task fails when the scan reports a finding. The output holds, for each finding, its audit in square brackets (`[unpinned-uses]`, `[artipacked]`, `[template-injection]`, `[github-app]`) and the file with its line.
  - Error: the task fails before it scans when the scanner on `PATH` is not the pinned version. The message names `task workflows:scan:install`.
  - `task workflows:scan:test` is the test runner of this change. It prints one line for each case, and it needs the pinned scanner on `PATH` and the `yq` of the runner.
- **What it hides:** the command line of the scanner, its level of strictness, and how it finds its config.

### The scanner install

- **Names:** `task workflows:scan:install DIR=<folder>`. The pin `ZIZMOR_VERSION` and `ZIZMOR_SHA256` in `Taskfile.yml`.
- **What a caller must know:**
  - `DIR` is required. The task needs the network, and it installs the linux amd64 binary.
  - Result: the task passes, and `<folder>/zizmor` is the scanner. The caller puts the folder on `PATH`.
  - Error: the task fails when the sha256 of the downloaded archive differs from the pin. Nothing is extracted.
  - A value of `ZIZMOR_SHA256` on the command line of the task takes the place of the pin for that call. The tests use it.
- **What it hides:** the name of the archive, the address of the release and the order of download, check and extract.

### The workflow and config files

- **Names:**
  - `.github/workflows/ci.yml`, job `ci`: after the step "Verify the cascade wiring", one step that runs `task workflows:scan:install`, then one that runs `task workflows:scan:test`, then one that runs `task workflows:scan`.
  - `.github/workflows/release.yml`, job `release-please`: the step that uses `actions/create-github-app-token` holds `owner`, `repositories`, `permission-contents: write` and `permission-pull-requests: write`, and no other `permission-` key.
  - Every file under `.github/workflows/`: no `run:` script holds `${{`; every step that uses `actions/checkout` holds `persist-credentials: false`; every step that uses `go-task/setup-task` holds the same `version` of the form `MAJOR.MINOR.PATCH`; no line holds `zizmor: ignore`.
  - The steps named "Login to GHCR": the token and the user stand in the `env` of the step.
  - `.github/zizmor.yml`: `rules.unpinned-uses.config.policies` holds `open-platform-model/docs-kit/*: ref-pin`, and the file holds no other rule.
  - `Taskfile.yml`: the `check` task runs `workflows:scan:test` and `workflows:scan`; `check:base` and `check:commit` run neither.
- **What a caller must know:** GitHub and the scanner read these keys. A new exception is a new line in `.github/zizmor.yml` together with a delta of the requirement on scanner exceptions. A new permission of the release token is a new `permission-` line together with a delta of the requirement on the token.
- **What it hides:** the names of the other steps, the names of the shell variables and the comments in the files.

## Libraries

Settled at Program design.

- cargo `zizmor` 1.33.1, new: `evidence/03-library-check-zizmor/sheet.md`. The change runs the release binary of that version from the GitHub project of the tool, checked against a committed sha256. It builds nothing from the crate.

## Docs

Settled at Slices and tests.

### New

- What the workflow scan is, how to install the scanner, what a red scan step means, how an exception is added (a line in `.github/zizmor.yml` with its reason and a delta of the spec), and how the scanner or the Task version is moved: `references/workflow-scan.md`.
- The tasks `workflows:scan`, `workflows:scan:test` and `workflows:scan:install`: the Commands table of `AGENTS.md`.
- Where to go for a red scan step or a workflow edit: a row of `CONTEXT.md`.

### Changed

- `task check` also runs the scanner tests and the scan, and `task check:base` is `task check` without the openspec check and without those two. Search for `task check` in `AGENTS.md`, `README.md` and `docs/publishing.md`.

### Retired

none

### Removed

none

## Slices

### S1: The scan task, its config and its tests

Delivers: An action pinned by a tag is refused; A checkout that keeps its credential is refused; An expression in a run script is refused; The docs-kit workflow at a release tag is accepted; A workflow of another repository at a tag is still refused; The config holds no other exception; No workflow carries an ignore comment; A token step with no permission is refused; A token step with an owner and no repository is refused; The downloaded archive matches the pin; The downloaded archive does not match the pin; The scanner on PATH is another version; The required job installs the scanner and runs the scanner tests
Seam: The workflow scan; The scanner install; The workflow and config files
May affect: none
Depends on: none
Done when: `task workflows:scan:test` passes with the pinned scanner on `PATH`, and `task cascade:wiring:check` passes.
Evidence: `evidence/02-fixed-tree/README.md` (outside tool: the config, the fixture trees, the two tasks and the wiring check on a copy of the tree); `evidence/01-scanner-run/README.md` (outside tool: the findings on today's tree)

### S2: The lines of the CI and publish jobs

Delivers: No run script of the repository holds an expression; The registry logins read the token and the user from the environment; Every checkout of the repository drops its credential; Both install steps name the same exact version
Seam: The workflow and config files
May affect: none
Depends on: S1
Done when: `task workflows:scan:test` passes, and `task cascade:wiring:check` passes.
Evidence: `evidence/02-fixed-tree/README.md` (outside tool: the findings that are left after each group of edits); `evidence/02-fixed-tree/proposed-workflows.diff.txt` (the draft of the edits); `evidence/04-outside-facts/README.md` (the Task version that CI runs today, and the fetch from a public repository)

### S3: The release token, and the scan of the repository

Delivers: The token step names its repository and its two permissions; The repository has no finding; The required job scans the repository; The check task runs the scanner tests and the scan
Seam: The workflow scan; The workflow and config files
May affect: none
Depends on: S2
Done when: `task workflows:scan` passes on the repository, and `task check` passes.
Evidence: `evidence/02-fixed-tree/README.md` (outside tool: what the scanner asks of a token step, and the scan with every fix); `evidence/04-outside-facts/README.md` (the library releases with the same token inputs, and the required check of `main`)
