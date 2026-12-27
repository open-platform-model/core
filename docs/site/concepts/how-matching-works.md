---
title: "How matching works"
description: "How a platform decides which Kubernetes objects a component becomes."
type: explanation
weight: 33
---

Open Platform Model (OPM) decides at render which Kubernetes objects each component becomes. It compares the component with the transformers of the platform. A transformer is a rule that turns a component into objects.

This page assumes you have read [What OPM is](/docs/start/what-is-opm/) and [Components and blueprints](/docs/concepts/components-and-blueprints/). It explains when a transformer fits, what happens when none does, and why OPM refuses to guess. Where the transformers come from is on [Platforms and catalogs](/docs/concepts/platforms-and-catalogs/).

## How it works

The component `web` of the app `shop` meets the transformers of a platform that uses the opm catalog:

{{< opm/component-to-objects >}}

### What a transformer asks for

A transformer has two halves: what a component must have, and what to make from it. These lines of the Deployment transformer say what it needs, shortened:

```cue
requiredLabels: {
	"core.opmodel.dev/workload-type": "stateless"
}

requiredResources: {
	(res.#ContainerResource.metadata.fqn): res.#ContainerResource
}
```

It fits a component that has a container and says that it is stateless. The transformer for a Service asks for something else: a container and the trait `expose`. It does not ask whether the component is stateless.

A transformer can ask for three things: resources, traits and labels. It fits when the component has all of them. It can also list traits that it can use but does not need. The Deployment transformer lists `scaling` this way: it puts `replicas: 3` on the Deployment, and it would also fit without the trait.

### Where the labels come from

You do not write the label `core.opmodel.dev/workload-type`. The container requires that somebody answers it, and the blueprint does: `bp.#StatelessWorkload` answers `stateless`. That one word is why `web` becomes a Deployment and not a StatefulSet.

You know this from a Service, whose `selector` picks Pods by their labels. Here the transformer selects, and the component carries the labels. The comparison stops at the cluster: a Service selects all the time, while matching happens once, during the render.

### One component, several objects

Matching does not stop at the first transformer that fits. Three fit `web`, and the CLI prints a line for each, shortened here:

```text
web ← deployment-transformer
web ← hpa-transformer
web ← service-transformer
```

The second one makes a HorizontalPodAutoscaler, but only for a component that sets autoscaling. `web` sets a fixed number of replicas, so two objects are left: a Deployment and a Service, both named `shop-web`.

The whole render is one evaluation in CUE: your instance, the catalogs and the comparison are put together at once. The CLI and the controller use the same code for it, so they make the same choices for the same instance and platform.

### When something is left over

Every resource and every trait of a component has to be handled by a transformer that fits. OPM looks at what is left over:

| What is left over | What happens |
| --- | --- |
| A resource | The render fails and names it |
| A trait that matters, such as `backup` | The render fails and names it |
| A trait marked optional, such as `expose` | The render goes on and warns |
| A whole component that no transformer fits | The render fails and names it |

The catalog marks each trait as optional or not, and a module can change that for its own component. See [Resources and traits](/docs/concepts/resources-and-traits/).

A failed render changes nothing in the cluster. `opm module vet` runs the same comparison, so you can find a gap before you publish. It uses the catalog versions of the module itself. To compare with a real platform, name it with `--platform`.

## Why it is built this way

### Why OPM fails instead of leaving something out

Take a database with a `backup` trait on a platform where nothing makes backups. OPM could render the database without them, and everything would look fine until the day you need one. So OPM stops, and names the trait. If you know about this gap and want the rest anyway, the CLI renders it with `--skip-unprovided` and warns about what it left out. The controller has no such option.

### Why the module does not name the transformer

A module that named its transformer would be tied to one platform. It says what it needs, and another platform can meet the same need with other objects, without a new version of the module.

## Common mistakes

### Writing the matching label yourself

`matchLabels` on a component is computed from what you attach. On a container without a blueprint, a label you write there is refused, also when it is the right one. Beside a blueprint, any other label or value is refused, and the right one changes nothing. Attach the blueprint for the kind of workload you want.

### Expecting `metadata.labels` to change the match

Labels under `metadata.labels` of a component end up on its Kubernetes objects. Matching never reads them.

### Overlooking the warning

`httpRoute` renders only beside `expose`. Without `expose`, no transformer handles the route, the trait is optional, and the render succeeds without an HTTPRoute. The warning is the only sign.

## What enforces this

Each rule names what refuses a violation. `cue` is the CUE language itself, and `kernel` is the part of OPM that renders, in the CLI and in the controller.

- `cue`: The matching labels of a component are exactly those of the parts it attaches.
- `cue`: A component with a container has a workload type.
- `kernel`: Every component fits at least one transformer.
- `kernel`: Every resource, and every trait that is not optional, is handled by a transformer that fits.
