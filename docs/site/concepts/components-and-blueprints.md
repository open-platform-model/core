---
title: "Components and blueprints"
description: "What a component is made of, and what a blueprint does for you."
type: explanation
weight: 30
---

Open Platform Model (OPM) describes an app as components. A component is one part of the app, put together from building blocks that a catalog publishes. A blueprint is a ready-made set of resources and traits, one for each common kind of workload.

This page assumes you have read [What OPM is](/docs/start/what-is-opm/) and [Modules and instances](/docs/concepts/modules-and-instances/). It explains what a component holds, what the blueprint adds, and how an app grows beyond one component. The building blocks themselves are on [Resources and traits](/docs/concepts/resources-and-traits/).

## How it works

The module `web_app`, deployed here as `shop`, has one component, `web`:

{{< opm/inside-a-component >}}

### What a component is made of

A component attaches building blocks of three kinds:

- A resource is something that must exist, such as a container.
- A trait says how it behaves, such as how many copies run.
- A blueprint brings several of both.

The letters before the dot say where a block comes from. `bp` and `tr` are short names for the blueprints and the traits of the opm catalog, the one that OPM publishes. The file imports them at its top:

```cue
import (
	bp "opmodel.dev/catalogs/opm/blueprints/v1beta2"
	tr "opmodel.dev/catalogs/opm/traits/v1beta2"
)
```

These lines are for major version 5 of the catalog. For major version 4, both paths end in `v1beta1`.

### Where its settings come from

A component has no settings of its own. Each part brings its settings under a name: the blueprint brings `statelessWorkload`, and the trait brings `expose`. The `spec` of `web` accepts the settings of all its parts together, and nothing else.

CUE checks that the parts agree. It also refuses a setting that no part defines. Without the line `tr.#Expose`, the block `expose` under `spec` would be an error, and not a setting that silently does nothing.

### What the blueprint does for you

`bp.#StatelessWorkload` does three things:

1. It attaches the container, and traits, such as those for scaling, restarts, updates and extra containers.
1. It gathers their settings under one name, `statelessWorkload`.
1. It says with a label what kind of workload this is: stateless, which means that it keeps no data.

The third one decides the most, because the platform looks for it. The opm catalog has a blueprint for each kind:

| Blueprint | For a workload that | Becomes |
| --- | --- | --- |
| `#StatelessWorkload` | runs in copies that can replace each other | Deployment |
| `#StatefulWorkload` | keeps data, and a name for each copy | StatefulSet |
| `#DaemonWorkload` | runs once on each node | DaemonSet |
| `#TaskWorkload` | runs once and ends | Job |
| `#ScheduledTaskWorkload` | runs on a schedule | CronJob |

Choosing a blueprint is close to choosing a Kubernetes kind. The comparison stops at the last column. The author chooses `stateless`, and the platform decides what that becomes, with its rules. The table shows the rules of the opm catalog. [How matching works](/docs/concepts/how-matching-works/) explains those rules.

### Parts that do not run

A component is often a workload, but it does not have to be. It can hold only configuration, the roles that an app needs, or a custom resource definition. Such a component attaches the resource directly and needs no blueprint.

### A larger app

An app grows by more components, not by larger ones. Seafile, an app for sharing files, has three:

{{< opm/one-module-many-objects >}}

`seafile` and `mariadb` attach the blueprint for stateful workloads, and `memcached` the one for stateless workloads. All three attach `expose`. Each component is matched on its own, so nothing in the module says how many objects there will be. Without the web address, the same module makes one object less, because the HTTPRoute is left out.

## Why it is built this way

### Why the settings come from the parts

A component that listed its own settings could contradict the parts it attaches. OPM computes the list instead, so each setting is defined in one place, by the catalog that knows what it means. A misspelled setting is refused for the same reason: no part defines it.

### Why a container needs a blueprint

A container alone does not say whether its copies can replace each other. OPM could assume that they can and make a Deployment. For a database that would be wrong, and nobody would notice until its data is gone. So the container asks what kind of workload it belongs to, and the blueprint is the answer.

## Common mistakes

### Attaching a container without a blueprint

The render stops, because the kind of workload is missing. A label that you write yourself does not help. Attach a blueprint for workloads in place of the container.

### Writing values outside the name of the blueprint

With `bp.#StatelessWorkload`, the image belongs under `statelessWorkload.container`. OPM copies it to where the platform reads it. An image under `spec.container` alone is refused, because the one that the blueprint requires is still missing.

### Expecting `expose` from the blueprint

A blueprint brings the workload, not what stands around it. A Service comes from `expose`, and a web address from a trait such as `httpRoute`. You attach both beside the blueprint. Volumes come with the blueprint for stateful workloads, but not with the one for stateless workloads.

## What enforces this

Each rule names what refuses a violation. `cue` is the CUE language itself, and `kernel` is the part of OPM that renders, in the CLI and in the controller.

- `cue`: A component accepts only the settings of the parts it attaches.
- `cue`: The parts of a component agree on every setting they share.
- `cue`: A component with a container has exactly one kind of workload, so two blueprints of different kinds conflict.
- `kernel`: Each component, also one that does not run, has at least one rule of the platform that fits it.
