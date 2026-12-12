# Build report: harden-ci-workflows

Base: main

## Slices and commits

| Slice | Tests commit | Code commit |
| --- | --- | --- |
| S1: The scan task, its config and its tests | `df1a393` test(workflows): cover the scan task, its config and the install | `b6f1348` ci(workflows): add the workflow scan tasks, their config and docs |
| S2: The lines of the CI and publish jobs | `bd64e58` test(workflows): cover the lines of the ci and publish jobs | `1875359` ci(workflows): harden the lines of the ci and publish jobs |
| S3: The release token, and the scan of the repository | `27b5c6a` test(workflows): cover the release token and the repository scan | `5846dca` ci(workflows): limit the release token and scan the repository |

The docs commit: `aadd34a` docs(references): name the token limit and the credential rules. The docs writer added one sentence to the "Workflow credentials" point of `references/release-publishing.md` (the limit of the release App token, the checkouts without a credential, the registry logins that read from `env`). It found every other doc true.

After the last commit, `task vet` and `task check:commit` pass, and `task workflows:scan:test` prints 21 passing cases with the pinned scanner on `PATH`.

## Stops of the build

- A resume. An earlier build session stopped before it closed a slice: it made no commit of the build, and it stopped for a reason outside the work. This run started again at S1, at the gate, with fresh writers. The files that the earlier session left in the tree (edits of `Taskfile.yml` and `i2c.yaml`, and fixture trees under `.tasks/workflows-scan/`) were set aside in a git stash named "leftover of the stopped build" before the first writer started, and no writer saw them. This report does not hold the assumptions, bugs and failed checks of the earlier run.
- No stop for an owner decision, no design flaw, and no hand-back of a writer.

## Checks that failed

- S3, at the code commit, first round: `task check` (a gate of task 3.6 and the Done when line of S3; it is not the check command of `i2c.yaml`) failed in the build worktree at `task generate:index:check`, with "FAIL: src/INDEX.md is out of date". The only difference is the title line: the index script takes the title from the name of the checkout folder, and the worktree folder is not named `core`. The slice changed no file of that check.
  - The run on the default branch: `task generate:index:check` on a clean detached worktree of `main`, in a folder with another name, fails the same way. So the failure is not the change's. It depends on the folder name of the checkout, not on a commit.
  - The run in a folder named `core`: on a clean detached worktree of the S3 code commit `5846dca`, in a scratch folder named `core`, `task check` as written exits 0, with every part green (the index check, the docs bundle check, the wiring check, the openspec check, the 21 scanner tests and the scan of the repository).
  - Every other part of `task check` also passes in the build worktree itself, run one by one.
  - What was done: the code commit went ahead on that evidence. The session did not ask the owner and wrote no answer record: the owner has not ruled on this failure. The required job of the pull request runs the same check in a folder named `core`.
- No red check, test-lock check, test command or check command failed in any slice. The red check passed on the first test writer in each slice, and the test lock held after each code writer.

## The test file patterns

The plan names one risk: the build reads the test file patterns of `i2c.yaml` before the first slice, and the tests commit of S1 adds this change's test files to them. The session read `i2c.yaml` again right after the tests commit of S1. From that commit on, every test lock of the build ran with the three patterns `src/pins/**`, `.tasks/workflows-scan-test.sh` and `.tasks/workflows-scan/testdata/**`.

## Guard tests

- "No workflow carries an ignore comment" (S1) guards the scenario of the same name: no workflow held `zizmor: ignore` before the change. Its break check: with an ignore comment added to the checkout line of `ci.yml` for one run, the case failed on its own assertion and named the file and the line; the file was restored.

## Disputed tests

None.

## Bugs fixed, fix slices and leads

- Bugs fixed: none. Fix slices: none.
- Lead (a bug from before the change, left as it is): `task generate:index:check`, and so `task check` and `task check:base`, pass only in a checkout whose folder is named `core`, because `.tasks/generate-index.sh` takes the title of `src/INDEX.md` from the folder name. Repro: run `task generate:index:check` in a linked worktree with another folder name. CI and the primary checkout are not reached.
- Lead (from the S3 test writer): the scan of the repository reads only the root `.github/` folder when the scanned folder is the root of a git checkout. In a copy of the tree with no git commit, the scanner also read the fixture trees under `.tasks/workflows-scan/testdata/` and reported their findings. A clone and the checkout of CI are git roots, so the scan is clean there; the scan of an unpacked archive of the repo would not be. The header of the test script says so.
- Lead (from the S3 test writer): the case "The required job scans the repository" accepts any arguments after `task workflows:scan`, because the scenario does not rule on a `DIR=` argument.

## Assumptions of the writers

S1, test writer:

- Must the install target folder exist before the call? No: the tests pass a folder that does not exist, as the CI step does.
- How does the mismatch case tell a refused archive from a task that never ran? It also requires that the stand-in for `curl` was called, and it uses the committed pin with no override, so the prepared archive always differs from it.
- How does the match case know that the binary came from the archive? It sets `ZIZMOR_SHA256` to the sha256 of the prepared archive, and compares the installed file byte for byte with the packed one.
- How is "fails before it scans" seen? The stand-in scanner of another version records every call that is not a version call, and the record must stay empty.
- How is "names the workflow file" matched? The output must hold the path of the workflow file of the fixture tree, and each tree has a file name of its own.
- What is "and nothing else" in `.github/zizmor.yml`? The whole file, read as data with its comments dropped, must equal the one pin policy. So no other top-level key is allowed either.
- Which repository is "another repository"? `open-platform-model/library`, with the same workflow file name, so that an exception that is too wide is caught.
- What does "runs `task X`" mean for a CI step? The `run:` script of the step holds `task X` as a whole word; the order of the steps is their order in the job.
- How are the stand-ins made runnable? The script copies them to its temporary folder with the exec bit, so the files in the repo need none.
- Not tested: that each exception has its reason in a comment (no scenario asks for it, and the YAML reader drops comments).
- A stub in the tests commit: the tasks `workflows:scan:install` and `workflows:scan` stood in `Taskfile.yml` as stubs that fail with "not implemented", beside the wiring task `workflows:scan:test`, so that each new test was red for the right reason. The code commit of S1 replaced both stubs.

S1, code writer:

- Where does the line on `task check` and the scan go? Left for S3, which changes the `check` task.
- Does the text on moving the Task version claim a fact that S1 does not make true? No: it is written as a procedure.
- The comment above the new CI step names the pin and no id of a plan.

S2, test writer:

- Which files are "every file under `.github/workflows/`"? The YAML files at the top level of that folder. A step is an entry of the `steps` of a job; a job that calls a reusable workflow has none.
- Can a case pass when it finds nothing to check? No: each case fails when it finds no workflow file, no run script, no checkout step or no install step.
- Which steps are a checkout or a Task install? The steps whose `uses` starts with `actions/checkout` or `go-task/setup-task`. The version case reads every workflow file, and it does not fix the value 3.55.0, because the spec gives only the form and the equality.
- Does the text value "false" count for `persist-credentials`? Yes.
- How does the login case find the token and the user without fixing the variable names? By the values in the `env` of the step, the job token secret and the actor. The script must name each of those variables as a shell variable and must hold no expression. Only the `env` of the step counts.
- Not tested: that no other path brings the value into the script, and a Task install by a `run:` script.

S2, code writer:

- Where does the comment on the version output go, now that the script no longer sets `VERSION`? Above the `env` of the publish step.
- No doc of S1 was made false by the edits.

S3, test writer:

- Must the repository be a git checkout for a clean scan? Yes (see the lead above).
- Are an expression with and without inner spaces the same value? Yes: the case drops white space before it compares `owner` and `repositories`.
- Must exactly one token step exist? No: every step of the `release-please` job that uses the token action must hold the inputs, and the case fails when there is none.
- Does a shell command `task <name>` inside a task count as running that task? Yes, in both directions, also through other tasks and through `deps`.
- Which step is "the step that runs `task workflows:scan:test`"? The first such step of the job.
- No test runs `task check`: that task runs the test script, so such a test would call itself without end.

S3, code writer:

- In which order does `check` run its parts? `check:base`, the openspec check, the scanner tests, the scan.
- Which task does `task publish:branch` run? `check:base`, as `Taskfile.yml` shows; the line of `docs/publishing.md` said `task check` and was corrected.
- How much of the `README.md` comment on `task check` changes? It now names every gate, because the old text was already incomplete.

Docs writer:

- Is the limit of the release token, with the checkout and login rules, a behaviour that a doc should name? Yes: one sentence in the existing point on workflow credentials, and no new file.

## Decisions of the session

- The commit scope `workflows` for the six commits of the slices, and `references` for the docs commit.
- The code commit of S3 went ahead although `task check` fails in the build worktree, on the evidence under "Checks that failed".
- The scanner on `PATH`: zizmor 1.33.1, first from the scratch folder of the run (its archive matches the committed sha256), then, from the code commit of S1 on, the binary that `task workflows:scan:install` itself downloaded into a scratch folder.

## Rules and commands

Project rules: i2c.yaml repo.rules.commit, repo.rules.release, AGENTS.md ## Text rules

Check command: task check:commit, passed before each code commit and before the docs commit; not run before the three tests commits

## Fix round

The first verify pass reported three findings, all of them text. The base of the round is `main`, the `Base:` branch of that verify report.

Findings, each with its route and its outcome:

- A sentence of `references/workflow-scan.md` (section "A red scan step") listed the test cases of the first slice as the full list, and the later slices made it false. Route: fix. Outcome: the sentence now names every group of the 21 cases.
- The comment of the `task check` line in `README.md` said "every gate" and left out the doc-comment limit and the scanner tests. Route: fix. Outcome: the list is complete.
- The gate tasks 1.6 and 2.6 of `tasks.md` did not name `task check`, which the tasks rule of `openspec/config.yaml` asks of every section. Route: fix, text only. Outcome: both tasks now name `task check` beside their other gates. Verify had run `task check` at the code commits of both sections, each on a clean checkout in a folder named `core`: it exits 0 at both. The session chose this route itself, because the finding cites a written rule and its fix changes no requirement, no design and no behaviour.

The code writer of the round looked for the same breach in the other docs of the diff (`AGENTS.md`, the help texts of `Taskfile.yml`, `docs/publishing.md`, `references/release-publishing.md`) and found none.

No finding needed a test, so the round has no tests commit. The test lock held against the commit that the code writer started from, `a50ebdc`. `task vet` passes.

The commit of the round: `3c688f0` docs(workflows): complete the lists of gates and of scanner cases.

No offending commit, no finding about a past commit, and no question to the owner. One item of the first verify report stays with the owner and has no answer record: `task check` fails in the build worktree only because the index check takes its title from the folder name of the checkout (see "Checks that failed" above). Verify confirmed both runs and calls it a failure of the checkout, not a finding of the change.

Leads of the first verify report, left as they are:

- The index check that depends on the folder name of the checkout (from before the change).
- The git stash "leftover of the stopped build" still exists; a stash is shared by every worktree of the repo. The owner drops it or keeps it.
- Two small repeats in `.tasks/workflows-scan-test.sh` (the same query in two cases, and one reader shape used twice).
- The stand-in for `curl` handles more output forms than the install task uses.
- `.claude/skills/core-schema-edit/SKILL.md` and `openspec/config.yaml` describe `task check` with older partial lists. The change did not make them false, but neither says that `task check` now needs the pinned scanner on `PATH`.
- The case "The required job scans the repository" accepts any arguments after `task workflows:scan`.
- A suggestion: the list of files in the Impact section of `proposal.md` leaves out `README.md`, `docs/publishing.md` and `references/release-publishing.md`.

Project rules: i2c.yaml repo.rules.commit, repo.rules.release, AGENTS.md ## Text rules

Check command: task check:commit, passed before the commit of the round

## Fix round

A second round, for text only. The verify pass after the first round reported one finding, a doc sentence. The owner allowed this round on 2026-12-12 in the Inbox thread "OPM: Release V1": to the question whether a second fix round is allowed without asking when all that is left is wrong text, the owner answered "Yes, in all seven changes". The session read that answer in the thread before it started the round. The base of the round is `main`.

The finding, with its route and its outcome:

- `references/workflow-scan.md` said that a scan of the repository does not read a tree inside it. That is true only in a git checkout: verify unpacked an archive of the repo into a folder with no git, and there the scanner also read the fixture trees and reported their findings. Route: fix, text only. Outcome: the sentence now names the condition (a git checkout, such as a clone or the checkout of CI) and says what happens in a copy with no git.

Text that the session had the writer correct in the same round, each of the same kind as the finding (prose of the change that was not exact), and each named by verify as a lead or a suggestion:

- The same sentence in the interface sheet of `design.md` now names the same condition.
- The list of test cases in `references/workflow-scan.md` (written in the first round) put the case on the release token step among the rules that hold for every workflow file. It is now an item of its own.
- The list of files in the Impact section of `proposal.md` now names `README.md`, `docs/publishing.md` and `references/release-publishing.md`.

The writer looked for the claim of the finding in the other docs of the diff and found it nowhere else. It changed text only: no code, no workflow, no test. It made its edits with a script that it fed to the shell, which the rules of this build forbid for a file edit; the session read the whole diff of the round word by word and found only the intended words, and the branch and its commits were untouched.

The test lock held against the commit that the writer started from, `741f36a`. `task vet` passes.

The commit of the round: `c4855cd` docs(workflows): name the git condition of the repository scan.

No offending commit, no finding about a past commit, and no new question to the owner. The item on `task check` in the build worktree stays with the owner as before, with no answer record.

Leads of the second verify report, left as they are: the two small repeats in the test script, the stand-in for `curl` that handles more than the install task uses, the case "The required job scans the repository" that accepts any arguments, the older partial lists on `task check` in `.claude/skills/core-schema-edit/SKILL.md` and `openspec/config.yaml`, the index check that depends on the folder name, the requirement text "each with its reason in a comment" that no test covers, and the fact that no release of core has run with the limited token yet.

Project rules: i2c.yaml repo.rules.commit, repo.rules.release, AGENTS.md ## Text rules

Check command: task check:commit, passed before the commit of the round
