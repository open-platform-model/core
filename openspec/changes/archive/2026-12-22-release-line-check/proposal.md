# Proposal

## Why

`main` releases major 2 and `v1` releases major 1. The module path stops a wrong major only at the publish, after the tag exists, and a tag can never be removed.

## What Changes

- A release line check refuses, on the release pull request and before release-please, a version of a major that a branch `v<major>` holds.
- The specs say that the `release` Environment admits `main` and `v1`, as it does today.

No file of the schema changes, so the change releases nothing.
