---
title: "Platforms and catalogs"
description: "What a catalog holds, how a platform chooses its catalogs, and which platform a render takes."
type: explanation
weight: 32
---

Open Platform Model (OPM) keeps the rules that turn an app into Kubernetes objects outside the app. They are in catalogs. A platform is the set of catalogs that a cluster uses, each at one version.

This page assumes you have read [Components and blueprints](/docs/concepts/components-and-blueprints/). It explains what a catalog holds, which platform a render takes, and what happens when a platform must bring something of its own. How the rules are applied is on [How matching works](/docs/concepts/how-matching-works/).

## How it works

A catalog goes two ways. Its building blocks go into modules, and its rules go into platforms:

{{< opm/roles-and-artifacts >}}

### What a catalog holds

A catalog holds two things. Its building blocks are the resources, traits and blueprints that an author attaches. Its rules are the transformers, which know what to make from those blocks.

OPM publishes one catalog, `opmodel.dev/catalogs/opm`, called the opm catalog here. It brings the blocks for common workloads, and the transformers that make Deployments, Services and other objects from them. Others can publish catalogs too.

The path of a catalog ends in its major version. The examples here use major 5, `opmodel.dev/catalogs/opm@v5`. Use it only with a CLI and a controller from version 1.5 on. Older ones do not stop an upgrade that can start an app on an empty disk, so use major 4 with them, such as `opm@v4` at version 4.11.0.

A catalog is a package in a registry, like a module. Nothing of it is installed in the cluster, because a transformer runs only during the render.

### A platform fixes one version of each

On a cluster, the platform is a resource of the kind `Platform`. There is one, and its name is `cluster`:

```yaml
apiVersion: opmodel.dev/v1alpha1
kind: Platform
metadata:
  name: cluster
spec:
  type: kubernetes
  registry:
    opmodel.dev/catalogs/opm@v5:
      version: 5.0.0
```

`registry` lists the catalogs that you choose, here one, at exactly version 5.0.0. On your own machine, a platform is a directory with the same content, [written in CUE](/docs/reference/definitions/catalogs-and-platforms/#platform).

### Two major versions of one catalog

Two major versions count as two catalogs, so `registry` can list `opm@v4` and `opm@v5` side by side. Each module renders with the one that it imports, and does not render when that one is missing. So you can move your modules one at a time. Change all the import lines of a module together, because a mix can leave out a trait with only a warning.

This works because major 5 gave every building block a new version, such as `v1beta2` after `v1beta1`. When two catalogs define the same block at the same version, OPM refuses the platform, also for modules that do not use the block.

### Which platform a render takes

The controller always takes the platform of its cluster. The CLI takes the first of these that it finds:

1. The directory that you name with `--platform`.
1. The platform of the cluster. The `opm instance` commands and `opm module apply` look for it. `opm module build` and `opm module vet` never do.
1. A platform that OPM makes from the catalog versions in your own `cue.mod/module.cue`, the one of your instance or of your module.

When the cluster has no platform, or you may not read it, the CLI warns and takes the third. When the cluster does not answer, `opm instance build` and `opm instance vet` go on as well, and the commands that need the cluster stop. With `--offline`, those two do not ask the cluster at all.

Every render prints a line that says which one it took, shortened here:

```text
platform: instance deps (opmodel.dev/catalogs/opm@v5 v5.0.0)
```

To render on your machine what the cluster renders, fetch its platform first:

```bash
opm platform pull ./cluster-platform
opm instance build ./shop --platform ./cluster-platform
```

### When the platform must bring a provider

Some needs have no answer that fits every cluster. The trait `backup` of the opm catalog says when to make a backup and how long to keep it. It names no backup tool, and the opm catalog has no transformer for it, on purpose. Another catalog on the platform has to bring one that makes the object of its tool. That catalog is the provider. You add it to `registry`, or the module that installs the tool registers it on the cluster. No published module does that yet.

A platform has at most one provider for such a trait. None is published for `backup`, so a module with this trait is refused, unless your platform team writes one or the module marks the trait as optional. The CLI renders everything else with `--skip-unprovided`. The controller has no such option, so the CLI refuses it when you apply an instance that the controller owns.

## Why it is built this way

### Why a platform fixes versions

A new version of a catalog can change the objects of every app on the cluster. So a catalog in `registry` moves only when somebody changes the number, in a file that can be reviewed and kept in Git.

### Why there is only one provider

With two providers for `backup`, OPM would have to pick one, and you would not know which tool holds your backups. Instead, it refuses the platform and names both.

## Common mistakes

### Waiting for a new catalog version to arrive

Nothing looks for the newest version. Change `version` in the `Platform` resource. For renders that use your own `cue.mod/module.cue`, change it there.

### Building and applying against two platforms

`opm module build` never reads the cluster, but `opm module apply` does. So what you saw can differ from what is applied. Compare the two `platform:` lines, or pass the same `--platform` to both.

### Overlooking that the platform was refused

When OPM refuses your change of the `Platform` resource, the controller keeps the last platform that it accepted, and your change has no effect. Look at the condition `Ready` of the `Platform` resource: it is `False` and names the reason.

## What enforces this

Each rule names what refuses a violation. `cue` is the CUE language itself, and `kernel` is the part of OPM that renders, in the CLI and in the controller.

- `cue`: A platform has each major version of a catalog at exactly one version.
- `kernel`: A trait such as `backup` has at most one provider on a platform.
- `kernel`: A building block at one version is defined by only one catalog of the platform.
- `kernel`: A component with a trait that needs a provider, and is not optional, renders only on a platform that has one.
