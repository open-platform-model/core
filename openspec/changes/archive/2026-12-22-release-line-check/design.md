# Design

The script `.github/scripts/release-line.sh` reads the untagged versions of `.release-please-manifest.json` and the branches of `origin`. The same file is in every repo that releases from more than one branch, so core copies it byte for byte. A refused version fails before a tag exists, where the module path check fails after it.

`v1` keeps its own workflow files, because the two lines of core share no workflow history. The check there is a change of that branch.
