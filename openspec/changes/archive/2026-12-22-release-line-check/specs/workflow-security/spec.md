## ADDED Requirements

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

## REMOVED Requirements

### Requirement: The release App key is read only by a main job in the release Environment
**Reason**: The Environment also admits `v1`, whose own workflow releases major 1.
**Migration**: "The release App key is read only by a job of main or v1 in the release Environment".
