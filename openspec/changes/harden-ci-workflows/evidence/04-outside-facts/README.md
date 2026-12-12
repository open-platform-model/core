# Facts from outside the repo

Read on 2026-12-12 with read-only calls of the GitHub API (`gh api`, `gh run view`, `gh pr list`). Nothing was written.

## The checks that `main` of core requires

`gh api repos/open-platform-model/core/rules/branches/main` lists five rules:

- `required_status_checks`: one check, `Validate schema` (the job `ci` of `ci.yml`).
- `workflows` (from the org): the org workflow `mention-guard.yml`.
- `pull_request` (squash only), `deletion` and `non_fast_forward`.

So a new job of its own would not block a merge. A step inside the job `Validate schema` does.

## The release App token with two permissions

- The README of `actions/create-github-app-token` at the commit that core pins (`64ab729a`, v3.3.0) says: with no `permission-<name>` input "the token inherits all of the installation's permissions". With `owner` and `repositories` both empty "access will be scoped to only the current repository". With `owner` set and `repositories` empty the token covers every repository of the installation.
- The release workflow of `library` names `owner`, `repositories`, `permission-contents: write` and `permission-pull-requests: write` on the same step, with the same action commit and the same App, since its commit `58f81515` of 2026-10-04.
- After that commit the App opened and released four library releases with that token: pull requests 210, 224, 229 and 236, released as `v1.0.0-beta.7` (2026-10-08) to `v1.0.0-beta.10` (2026-10-23). Each release has the author `opm-release-please[bot]`.

So release-please opens its pull request, sets its labels, creates the tag and creates the release with those two permissions. Core runs the same action at the same version (`googleapis/release-please-action` v5.0.0) with the same App. No core release has run with a scoped token yet.

## The Task version

- `go-task/setup-task` at the commit that core pins (`a00fbb05`, v2.2.0) takes the input `version`, "Version to use. Example: 3.4.2", with the default `3.x`. It also takes an optional input `checksum`, "Expected SHA256 checksum of the downloaded Task archive".
- The newest stable release of Task is v3.55.0, published on 2026-12-01.
- The last green run of `ci.yml` on `main` (run 48977557215, 2026-12-12) logged `Successfully setup Task version v3.55.0`. So `3.x` resolves to 3.55.0 today, and the Taskfile of core passes under it.

## The checkout in the CI job

- Core is a public repository (`visibility: public`).
- Two later steps of the job `ci` run `git fetch origin "$BASE_REF"`, on pull requests only. A fetch from a public repository needs no credential, so the checkout can drop its stored credential.
- `task publish:branch` and the scripts it runs (`.tasks/branch-tag.sh`) use git only on the local clone: `rev-parse`, `status`, `tag -l` and `show`.

## The open pull request on the workflows

Pull request 149 (Dependabot) moves the `uses:` line of the App token step in `release.yml` from v3.3.0 to v3.4.0. This change adds lines under the `with:` of that step and leaves the `uses:` line as it is.
