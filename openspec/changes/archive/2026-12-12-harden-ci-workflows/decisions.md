# Decisions

The ledger tool printed this file from questions.yaml. Do not edit it: the next print writes it again.

## Least confident

### How strict is the scan that gates a pull request?

> The default level, offline, and any finding fails

**Doubt:** An offline scan at the default level does not see an action with a known vulnerability, and it does not see a token or the repository name in a run script; only the tests of this change hold those two.

### How is the docs-kit tag pin excepted?

> A pin policy for the docs-kit repository only: a ref is enough there, and every other action needs a full commit SHA

**Doubt:** The policy accepts any ref of the docs-kit repository, a branch included; only the docs pin check holds the ref to a release tag.

### How do the tests of this change count as tests in a build of core?

> The first slice adds the script and its fixture trees to the test file patterns of i2c.yaml, the test command stays task vet, and the tests of this change run with task workflows:scan:test

**Doubt:** The build reads the test file patterns before the first slice, so a build that does not read i2c.yaml again after the tests commit of the first slice counts no test file of this change.

### Which inputs does the release App token step name?

> The owner, this repository, and the two permissions contents: write and pull-requests: write, the form that library uses

**Doubt:** No release of core has run with the limited token: if release-please in core needs a permission that the library releases did not, the release job fails on the first push to main after the merge.

### Which version of Task do the two install steps name?

> 3.55.0 in both steps, with no checksum

**Doubt:** An exact version without a checksum still trusts the release files of the Task project: a replaced file of that release would run in the job that can write packages.

## Product design

| Decision | Decided | By |
| --- | --- | --- |
| Which findings of the workflow scanner are fixed before 1.0.0? | Every scanner finding, in one change for each repo | owner |
| How is the docs-kit publish workflow pinned? | It stays pinned by release tag, and the scanner exception is recorded | owner |
| Do the hardening changes add a workflow scanner to CI? | Fixes, and the scanner as a check on every pull request | owner |
| What happens to each of the eleven findings that the scanner reports in core? | Fix seven and except the four docs-kit tag pins: the App token names its repository and its permissions, the three scripts read their values from the environment, and the three checkouts drop their credential | agent |
| What happens to the three weaknesses of the October list that the default level of the scanner does not report? | Fix all three in this change, and hold each fix with a test that reads the workflow files | agent |
| How strict is the scan that gates a pull request? | The default level, offline, and any finding fails | agent |

### Which findings of the workflow scanner are fixed before 1.0.0?

> Every scanner finding, in one change for each repo

**Why:** The owner, on 2026-12-11, in the thread of the road to 1.0.0: "I would also do the hardening pass."

**Not chosen:**

- Only the findings on the release path: Known findings ship in 1.0.0

---

### How is the docs-kit publish workflow pinned?

> It stays pinned by release tag, and the scanner exception is recorded

**Why:** The owner, on 2026-12-11: "I believe we have immutable tags configured in github, which should garantuee this"

**Not chosen:**

- It moves to a commit SHA like every other action: The site would no longer trust the signed bundle

---

### Do the hardening changes add a workflow scanner to CI?

> Fixes, and the scanner as a check on every pull request

**Why:** recommendation: A fix that no check holds comes back, and the exception for the docs workflow pin needs a place that a tool reads.

**Not chosen:**

- Fixes only: Nothing stops a finding from coming back

---

### What happens to each of the eleven findings that the scanner reports in core?

> Fix seven and except the four docs-kit tag pins: the App token names its repository and its permissions, the three scripts read their values from the environment, and the three checkouts drop their credential

**Why:** The owner decided the docs-kit pin. Each of the other seven has a plain fix that changes no behaviour of a release.

**Not chosen:**

- Fix the seven and move the docs-kit workflow to a commit SHA: The owner decided that the docs-kit workflow stays pinned by tag, and a spec of core says that its ref is never a SHA

---

### What happens to the three weaknesses of the October list that the default level of the scanner does not report?

> Fix all three in this change, and hold each fix with a test that reads the workflow files

**Why:** They are the same weaknesses as the reported ones, in the same lines or the next ones, and the owner asked for every finding of the list.

**Not chosen:**

- Fix only what the scanner reports: The token and the repository name stay in script text, and the Task version stays a range, although the October list of core names them

---

### How strict is the scan that gates a pull request?

> The default level, offline, and any finding fails

**Why:** The default level gives the findings of the list, and an offline run gives the same result on the same tree.

**Not chosen:**

- The pedantic level: It adds findings on permission comments and concurrency groups, which the list of the owner does not name
- The default level with the online audits: A required job would then fail on a GitHub API error, or on an advisory of that day, in a pull request that changed no workflow

---

### Critical behaviours

| Behaviour | Criterion | Why | Marked by |
| --- | --- | --- | --- |
| The workflow scanner runs in the required job of every pull request and a finding fails it | security | It decides whether a workflow that can hold a write token or a secret merges with a known unsafe form. | agent |
| Every scanner exception stands in one config file with its reason | security | An exception that is wider than written lets an unpinned action run with the rights of a publishing job. | agent |
| The release App token is limited to this repository and to two permissions | security | The token is the strongest credential of the repo: it decides what a step of the release job can change, and in which repositories. | agent |
| No run script of a workflow holds a GitHub expression | security | A value that is pasted into a script is run as code, in jobs that hold the registry token or the release token. | agent |
| No checkout keeps its credential | security | A kept credential lets every later step of a job, and every tool it runs, act with the token of the job. | agent |
| Task is installed at one exact version | security | The version decides which binary runs in the branch publish job, which holds a token that can write packages. | agent |

## Architecture design

| Decision | Decided | By |
| --- | --- | --- |
| Which scanner runs, and how does CI get it? | zizmor 1.33.1, as its release binary for linux amd64, downloaded by a task and checked against a sha256 in Taskfile.yml before it is extracted | agent |
| Where in CI does the scan run? | As steps of the required job Validate schema, after the docs-kit pin check | agent |
| Which local check tasks run the scan? | Only task check: it runs the scanner tests and the scan | agent |
| How is the docs-kit tag pin excepted? | A pin policy for the docs-kit repository only: a ref is enough there, and every other action needs a full commit SHA | agent |
| How do the tests of this change count as tests in a build of core? | The first slice adds the script and its fixture trees to the test file patterns of i2c.yaml, the test command stays task vet, and the tests of this change run with task workflows:scan:test | agent |
| Test seam of the workflow scan: where do its tests go? | Through task workflows:scan, on fixture trees and on the repository, with the real scanner at the pinned version and no network | agent |
| Test seam of the scanner install: where do its tests go? | Through task workflows:scan:install, with a stand-in for curl that hands over a prepared archive | agent |
| Test seam of the workflow and config files: where do their tests go? | The files themselves, read as YAML by the test script | agent |
| Test seam of what GitHub runs: where do its tests go? | Not proven by a test: the pull request of this change shows the CI job and the branch publish in a real run, and the first push to main after the merge shows the release job | agent |

### Which scanner runs, and how does CI get it?

> zizmor 1.33.1, as its release binary for linux amd64, downloaded by a task and checked against a sha256 in Taskfile.yml before it is extracted

**Why:** It is the form of the other five repos, and it follows the custom of core: one pin in the Taskfile and a checksum before a tool runs.

**Not chosen:**

- The action of the scanner project, pinned by a commit SHA: The scan would then have no local task, its tests could not run it on fixture trees, and one more action would run in the required job

---

### Where in CI does the scan run?

> As steps of the required job Validate schema, after the docs-kit pin check

**Why:** A step of the one required check blocks a merge from the first day, with no change of the ruleset.

**Not chosen:**

- As a job of its own in ci.yml: The job would not be required, so a red scan would not stop a merge until the owner adds the check to the ruleset
- As a workflow of its own: The same, and one more workflow file to keep hardened

---

### Which local check tasks run the scan?

> Only task check: it runs the scanner tests and the scan

**Why:** The check before a pull request should show what CI will show, and the job with the write token should run no more code than today.

**Not chosen:**

- check:base too: The branch publish job would then download and run the scanner with a token that can write packages
- No aggregate task: A finding would show first in CI, after the push

---

### How is the docs-kit tag pin excepted?

> A pin policy for the docs-kit repository only: a ref is enough there, and every other action needs a full commit SHA

**Why:** It excepts exactly what the owner decided, the docs-kit repository, and nothing else.

**Not chosen:**

- An ignore of the pin audit for docs.yml and release.yml: The ignore goes by file, so any other action at a tag in those two files would pass too
- An ignore comment on each of the four lines: The exceptions would then stand in the workflows, and the six repos keep every exception in one config file

---

### How do the tests of this change count as tests in a build of core?

> The first slice adds the script and its fixture trees to the test file patterns of i2c.yaml, the test command stays task vet, and the tests of this change run with task workflows:scan:test

**Why:** The lock is what protects the tests, and it needs only the patterns. The scanner tests still run in CI on every pull request.

**Not chosen:**

- A new task test runs task vet and the scanner tests, and becomes the test command: Every later build of a schema change would then need the scanner on PATH
- Leave i2c.yaml as it is: The build would count no file of this change as a test file, so nothing would lock the tests against the code writer

---

### Test seam of the workflow scan: where do its tests go?

> Through task workflows:scan, on fixture trees and on the repository, with the real scanner at the pinned version and no network

**Why:** It catches a rule that stops refusing, an exception that stops holding, and a finding in the repository. It misses the audits that need the GitHub API and the stricter levels.

---

### Test seam of the scanner install: where do its tests go?

> Through task workflows:scan:install, with a stand-in for curl that hands over a prepared archive

**Why:** It catches an archive that differs from the pin and is still extracted. It misses that the real download works, which the install step of every CI run shows.

---

### Test seam of the workflow and config files: where do their tests go?

> The files themselves, read as YAML by the test script

**Why:** It catches a removed scan step, a value back in a run script, a Task range, a checkout without the setting, and a changed input of the token step. It misses that GitHub runs the files as written.

---

### Test seam of what GitHub runs: where do its tests go?

> Not proven by a test: the pull request of this change shows the CI job and the branch publish in a real run, and the first push to main after the merge shows the release job

**Why:** No test of the repo can start a workflow, and the same token inputs already work in library.

**Not chosen:**

- A rehearsal of a release in a scratch repository with the same App: It needs a new repository under the org rulesets and an install of the release App there, and four releases of library already ran with the same inputs on the same action

## Program design

| Decision | Decided | By |
| --- | --- | --- |
| What does a caller of the scan use, and how does it tell a finding from a missing scanner? | task workflows:scan with an optional DIR. It fails with the output of the scanner on a finding, and it fails before the scan, with a message that names the install task, when the scanner on PATH is not the pinned version | agent |
| Which inputs does the release App token step name? | The owner, this repository, and the two permissions contents: write and pull-requests: write, the form that library uses | agent |
| How does a run script get a value that it took from a GitHub expression? | From an env block of its own step, read as a quoted shell variable; the repository name comes from GITHUB_REPOSITORY, which the runner sets | agent |
| Which version of Task do the two install steps name? | 3.55.0 in both steps, with no checksum | agent |
| Which spec holds the new rules, and what are the files called? | Seven added requirements in workflow-security; the config is .github/zizmor.yml, the test script .tasks/workflows-scan-test.sh, and its fixture trees stand under .tasks/workflows-scan/testdata/ | agent |

### What does a caller of the scan use, and how does it tell a finding from a missing scanner?

> task workflows:scan with an optional DIR. It fails with the output of the scanner on a finding, and it fails before the scan, with a message that names the install task, when the scanner on PATH is not the pinned version

**Why:** It is the form of the other repos, and the two errors read differently: one shows findings with their audit and line, the other names the install task.

**Not chosen:**

- A script under .tasks that wraps the scanner: One more file with the command line in it, where three lines of the Taskfile are enough

---

### Which inputs does the release App token step name?

> The owner, this repository, and the two permissions contents: write and pull-requests: write, the form that library uses

**Why:** The same action, App and release tool already cut four library releases with exactly these inputs, and a reader sees the limit in the file.

**Not chosen:**

- Only the two permissions, with no owner and no repository: The limit to this repository would then rest on a default of the action that no line of the workflow shows

---

### How does a run script get a value that it took from a GitHub expression?

> From an env block of its own step, read as a quoted shell variable; the repository name comes from GITHUB_REPOSITORY, which the runner sets

**Why:** A value in the env of one step reaches only that step, and the shell never reads it as code.

**Not chosen:**

- From an env block of the workflow: The wiring check allows only CUE_VERSION and CUE_REGISTRY in the workflow env of release.yml, and a token there would reach every step of every job

---

### Which version of Task do the two install steps name?

> 3.55.0 in both steps, with no checksum

**Why:** It is the version that CI runs today, so nothing changes on the day of the merge, and a new release no longer arrives by itself.

**Not chosen:**

- 3.55.0 in both steps, with the checksum of the archive: Each Task bump would move four values by hand in two files, and the other repos of this pass fix the version only
- 3.52.0, the version on the machine of the owner: CI has never run the Taskfile of core under that version

---

### Which spec holds the new rules, and what are the files called?

> Seven added requirements in workflow-security; the config is .github/zizmor.yml, the test script .tasks/workflows-scan-test.sh, and its fixture trees stand under .tasks/workflows-scan/testdata/

**Why:** The rules are of the same kind as the six that workflow-security holds, and the file names equal those of the other repos.

**Not chosen:**

- A new capability for the scanner, with the same file names: Two capabilities would then hold rules on the same four workflow files

## Slices and tests

| Decision | Decided | By |
| --- | --- | --- |
| How is the change cut into slices? | Three slices: the scan task with its config and tests; the lines of the CI and publish jobs; the release token together with the scan of the repository in CI and in task check | agent |
| Where do the docs of the change go? | A new reference file for the workflow scan, three rows in the Commands table of AGENTS.md, and a row in CONTEXT.md | agent |

### How is the change cut into slices?

> Three slices: the scan task with its config and tests; the lines of the CI and publish jobs; the release token together with the scan of the repository in CI and in task check

**Why:** Each slice ends green, the scan of the repository turns on with the last fix, and the one risky edit stands in a slice of its own.

**Not chosen:**

- Two slices, as in library: the scanner, then every fix: The token fix would ride with nine other edits, so a failed release would be harder to trace to it
- One slice for each kind of finding: Five rounds of test writer and code writer for edits of one to four lines each

---

### Where do the docs of the change go?

> A new reference file for the workflow scan, three rows in the Commands table of AGENTS.md, and a row in CONTEXT.md

**Why:** A red scan step sends a reader to one file that says what the scan is, how to install the scanner and how an exception is added.

**Not chosen:**

- A section in references/release-publishing.md: The scan covers the CI workflow too, and that file is about releases
