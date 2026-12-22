## ADDED Requirements

### Requirement: main releases no major that has its own branch

On a push to `main`, `release.yml` MUST run `.github/scripts/release-line.sh check` before release-please, in a job with `contents: read` and no Environment, and release-please MUST need that job. The required CI job MUST run the same check on a pull request, with its base branch. The check MUST refuse a version of `.release-please-manifest.json` that has no tag yet and whose major a branch `v<major>` of `origin` holds.

#### Scenario: A version of major 1 on main

- **WHEN** the branch `v1` exists and a push to `main` carries an untagged `1.2.0` in the manifest
- **THEN** the job fails, release-please is skipped and no tag is made

#### Scenario: A version that v1 released

- **WHEN** `v1.2.1` is tagged on `v1` and a push to `main` carries `1.2.1` in the manifest
- **THEN** the job fails, because the tag is not in the history of `main`

#### Scenario: The next version of major 2

- **WHEN** no branch `v2` exists and the release pull request on `main` sets an untagged `2.0.1`
- **THEN** the check passes
