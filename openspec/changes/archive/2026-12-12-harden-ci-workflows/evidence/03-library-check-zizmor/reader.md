# Reader notes: cargo zizmor 1.33.1

Written by the session on 2026-12-12, from the sheet and from the GitHub API. No separate reader agent ran.

- Flags of the sheet: none.
- Look-alike name: none found. A search of GitHub repositories for the name lists `zizmorcore/zizmor` first (about 7,300 stars), then tools of the same organisation. The release file of this change comes from that project.
- Security reports: the project has one published advisory (GHSA-f42p-wjw5-97qh, 2026-07-21, medium: debug logging prints the GitHub credentials that it was given). The scan of this change runs offline, with no token and no debug logging, so the advisory does not reach it. The repository has no `SECURITY.md` at its root.
- The sha256 of the release file `zizmor-x86_64-unknown-linux-gnu.tar.gz` of v1.33.1 that the GitHub API reports equals the sha256 of the downloaded file: `3e6a301c7a820a2501915f5a9de8c0486da82bdec7965f068477538a98743d43`.
- Scorecard and dependencies: unknown on the sheet. The change runs the prebuilt release file, checked against a committed sha256, and builds nothing from the crate.
