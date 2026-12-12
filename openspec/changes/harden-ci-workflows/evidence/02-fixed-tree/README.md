# The proposed edits on a copy of the tree

Run on 2026-12-12 on a throwaway copy of core at `origin/main` (`e348efd`), outside the repo, with zizmor 1.33.1 offline and mikefarah yq 4.54.3. Nothing of the copy is committed. The two files beside this note are drafts for the reader: the build writes the real files.

- `proposed-zizmor-config.txt`: the draft of `.github/zizmor.yml`, with the one exception.
- `proposed-workflows.diff.txt`: the draft edits of `release.yml`, `branch-publish.yml` and `ci.yml`.

## The scan after each group of edits

| State of the copy | Findings at the default level |
| --- | --- |
| Today's tree | 11 (see `../01-scanner-run/README.md`) |
| Plus the config with the docs-kit pin policy | 7: `github-app` 1, `template-injection` 3, `artipacked` 3 |
| Plus `persist-credentials: false` on the three checkouts | 4: `github-app` 1, `template-injection` 3 |
| Plus the values moved out of the four scripts | 1: `github-app` |
| Plus the repository and the two permissions on the App token step | 0, exit 0 |

## What the scanner asks of an App token step

Tried on copies of the fixed `release.yml`:

- With `permission-contents` and `permission-pull-requests` and with no `owner` and no `repositories`: no finding. The token then covers only the repository of the run.
- With `owner` and no `repositories`: one `github-app` finding, "use `repositories` to scope the token to specific repositories".
- With `owner` and `repositories` and no `permission-*` input: one `github-app` finding, "specify at least one `permission-<name>` input".

So the scanner refuses a step with no permission named, and a step that names an owner and no repository.

## The other checks on the fixed copy

With every edit of the draft diff, the exact Task version and the three scan steps after "Verify the docs-kit pins agree":

- `bash .tasks/cascade/wiring-check.sh` (offline): `cascade wiring: ok`, exit 0. The wiring check allows only pinned actions before its own step, and the scan steps stand after it. It does not read the inputs of the App token step.
- `bash .tasks/opm-docs.sh pin-check`: `OK: every docs-kit publish.yml ref names v0.11.0`, exit 0.

## The two tasks on the fixed copy

The copy got the pin (`ZIZMOR_VERSION`, `ZIZMOR_SHA256`) and the tasks `workflows:scan:install` and `workflows:scan` in the form that the design gives. Run with Task 3.52.0, the version of this machine. A stand-in for `curl` on `PATH` handed over a prepared archive in place of the download.

| Case | Result |
| --- | --- |
| Install, the real archive of the release, the pin as committed | exit 0, the folder holds `zizmor` |
| Install, another archive, the pin as committed | `sha256sum` reports FAILED, the task fails (exit 201), and the folder holds only the archive: nothing was extracted |
| Install, another archive, with its own sha256 as `ZIZMOR_SHA256=<value>` on the command line | exit 0, the folder holds the binary of that archive. So a value on the command line takes the place of the pin for one call, which the tests use |
| Scan, with a scanner on `PATH` that reports version 0.0.0 | the task fails before it scans (exit 201), with the message `zizmor is not 1.33.1 on PATH: run task workflows:scan:install DIR=<a folder on PATH>` |
| Scan of the repository, with the pinned scanner | exit 0 |
| Scan of a fixture tree with `DIR=.tasks/workflows-scan/testdata/<case>`, a workflow at a tag | the output holds `error[unpinned-uses]` and the file with its line, and the task fails |

## Fixture trees inside the repo

- A scan of the repo root reads no workflow under `.tasks/workflows-scan/testdata/<case>/.github/workflows/`: with two fixture trees present, one of them with an action pinned by a tag, the root scan still reports nothing.
- A scan of one fixture tree (`zizmor --offline --no-progress .tasks/workflows-scan/testdata/<case>`) reads that tree under the config of the repo root: the tree with the docs-kit workflow at a tag reports nothing, and the tree with `actions/checkout` at a tag reports `unpinned-uses`.
- The same docs-kit tree copied outside the repo, where no config is found, reports `unpinned-uses`. So the pin policy is what accepts it.
