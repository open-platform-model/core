# Proposal

## Why

The tools of OPM release 1.0.0 soon, and the CI workflows of core on `main` still hold the weaknesses that a workflow scanner reports. The release App token holds every permission of the App. Three run scripts paste a GitHub value into shell text. Three checkouts leave the token of the job in the clone. The docs-kit workflow is pinned by a tag with no recorded exception. No check runs a scanner today, so a fixed finding can come back unseen. The owner decided that every scanner finding is fixed before 1.0.0 and that the scanner runs on every pull request (tracker: open-platform-model/.github issue 38).

## What Changes

- The workflow scanner zizmor, at one exact version, scans the workflows and the Dependabot config through a new task, `task workflows:scan`. It runs offline. Any finding fails it.
- The required "Validate schema" job installs the scanner, checks the download against a sha256 that this repo commits, runs the scanner tests and scans the repository. `task check` runs the tests and the scan too. `task check:base`, which the branch publish job runs, does not.
- One config file, `.github/zizmor.yml`, holds every exception with its reason. There is one: the docs-kit workflow may be pinned by release tag.
- The release App token names this repository and two permissions, `contents: write` and `pull-requests: write`.
- No run script holds a GitHub expression. The two registry logins, the module publish and the step that starts CI on the release branch read their values from the environment.
- The three checkouts set `persist-credentials: false`.
- The two steps that install Task name the exact version 3.55.0 in place of the range `3.x`.
- `i2c.yaml` names the scanner test script and its fixture trees as test files.

## User stories

- As the owner, I want a pull request that adds an unsafe workflow form to fail the required check, so that a fixed finding cannot come back unseen.
- As the owner, I want the release token to reach only this repository with two permissions, so that a step of the release job cannot change more than a release needs.
- As a reviewer, I want every scanner exception in one file with its reason, so that I can see what the repo accepts and why.
- As a contributor, I want one task that runs the same scan as CI, so that I see a finding before I push.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `workflow-security`: seven added requirements. The workflow scanner runs in the required job. The scanner is pinned and checked before it runs. The scanner exceptions stand in one config file. The release App token is limited to this repository and to two permissions. No run script holds a GitHub expression. No checkout keeps its credential. Task is installed at one exact version. No existing requirement changes.

## Impact

**SemVer: no release.** No file under `src/` changes, so `opmodel.dev/core@v2` publishes nothing new, and the change does not use the beta break licence. The commits of the build have the type `ci` or `test`, which release-please hides in this repo. No change is breaking.

**Downstream consumers:** none is reached. `library`, `cli`, `opm-controller`, the catalogs and `modules` read the published module, which does not change, and none of them has anything to do.

**Files:** `Taskfile.yml`, `.github/zizmor.yml` (new), `.github/workflows/ci.yml`, `.github/workflows/release.yml`, `.github/workflows/branch-publish.yml`, `.tasks/workflows-scan-test.sh` with its fixture trees (new), `i2c.yaml`, `AGENTS.md`, `CONTEXT.md`, `README.md`, `docs/publishing.md`, `references/release-publishing.md` and `references/workflow-scan.md` (new). No `src/*.cue` file and no `SPEC.md` section changes.

**New tool:** zizmor 1.33.1 runs in CI and in `task check`. A machine that runs `task check` needs that version on `PATH`. The install task covers linux amd64.

**Open pull requests:** the Dependabot pull request 149 moves the `uses:` line of the release token step to a new version of the action. This change adds lines under the `with:` of the same step and leaves the `uses:` line as it is. This change does not merge, close or edit that pull request. Whichever lands second takes the other in with a merge of `main`.

**Risk:** no release of core has run with the limited token. The same action, the same App and the same release tool cut four releases of `library` with the same inputs. The design says what the first run on `main` shows and how a failure is fixed.

## Enhancement

None.
