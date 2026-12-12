# The scanner on today's tree

Run on 2026-12-12 in a worktree of core at `origin/main` (`e348efd`), with zizmor 1.33.1, offline, with no config file.

The scanner is the release file `zizmor-x86_64-unknown-linux-gnu.tar.gz` of v1.33.1, downloaded from the GitHub project of the tool. Its sha256 is `3e6a301c7a820a2501915f5a9de8c0486da82bdec7965f068477538a98743d43`, the value that the GitHub API reports for that file.

## The commands

```sh
zizmor --offline --no-progress . > regular-before.txt 2>&1; echo $? > regular-before.exit
zizmor --offline --no-progress --persona pedantic . > pedantic-before.txt 2>&1
zizmor --offline --no-progress --persona auditor . > auditor-before.txt 2>&1
```

## The default level: 11 findings, exit 14

| Audit | Level | Where | On the October list |
| --- | --- | --- | --- |
| `github-app` | error | `release.yml:38`, the App token step names no permission | yes |
| `template-injection` | error | `release.yml:99`, `github.actor` in the script of the registry login | yes |
| `template-injection` | error | `branch-publish.yml:49`, the same login line | yes |
| `template-injection` | info | `release.yml:106`, the version output in the publish script | yes |
| `artipacked` | warning | `release.yml:79`, a checkout that keeps its credential | yes |
| `artipacked` | warning | `branch-publish.yml:31`, the same | yes |
| `artipacked` | warning | `ci.yml:22`, the same | yes |
| `unpinned-uses` | error | `docs.yml:66`, `:77`, `:88` and `release.yml:134`, the docs-kit workflow by tag | yes, as the exception |

The scanner reports nothing in `dependabot.yml`.

## What the default level does not report

- `release.yml:62`, `github.repository` in the script that starts CI on the release branch. The stricter levels report it (low).
- The token `secrets.GITHUB_TOKEN` in the two login lines. The stricter levels report it (low).
- The Task version `3.x` in `ci.yml:38` and `branch-publish.yml:46`. No level reports a floating tool version.

## The stricter levels: 24 findings each

The pedantic and the auditor level give the same 24 findings on this tree. They add 13 findings of low severity to the 11 above: 3 `template-injection` (the two tokens and `github.repository`), 3 `concurrency-limits` and 7 `undocumented-permissions`.

## The files

- `regular-before.txt`, `regular-before.exit`: the default level.
- `pedantic-before.txt`, `auditor-before.txt`: the stricter levels.
