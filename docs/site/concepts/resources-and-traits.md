---
title: "Resources and traits"
description: "What a resource is, what a trait adds to it, and who decides whether a trait may be missing."
type: explanation
weight: 31
---

Open Platform Model (OPM) has two basic building blocks for apps. A resource is something that must exist, such as a container. A trait says how it behaves, such as how many copies run. A catalog publishes both, and a component attaches them.

This page assumes you have read [Components and blueprints](/docs/concepts/components-and-blueprints/). It explains what sets the two apart, which of them may be missing, and what you do when no building block fits.

## How it works

Here is the component `web` once more. This time, look at the small boxes. They show one resource, two traits, and a label that comes with the blueprint.

{{< opm/inside-a-component >}}

### A resource must exist

`web` has one resource, `container`. The opm catalog, which OPM publishes, has more, such as volumes, ConfigMaps, Secrets, roles and custom resource definitions.

Whatever a component attaches as a resource, the platform has to turn into something. When it cannot, the render fails.

### A trait says how it behaves

A trait needs a resource to act on. `scaling` says how many copies of the container run, and `expose` says on which port others reach it. Some traits change an object that is there anyway: `scaling` sets the replicas of the Deployment. Others lead to an object of their own: `expose` leads to a Service.

A trait can name the resources it is meant for. This is the trait `scaling` in the catalog, shortened:

```cue
#ScalingTrait: c.#Trait & {
	optional: bool | *true

	appliesTo: [res.#ContainerResource]

	spec: scaling: #ScalingSchema
}
```

`appliesTo` names the container. `spec` holds the settings, under the name of the trait.

### Both have a version of their own

A module imports its building blocks from a package that ends in a version: `traits/v1beta1` in major version 4 of the opm catalog, and `traits/v1beta2` in major version 5. You can read it like the version of a Kubernetes API: an `alpha` version can still change in any way, and from `beta` on, no setting is taken away within one major version of the catalog. The comparison stops at the cluster. Nothing is installed there for a resource or a trait, because only the render reads them.

Some blocks of the opm catalog are still `alpha`, such as `objects` and `backup`. They come from a package of their own: `v1alpha1` in major version 4, and `v1alpha2` in major version 5.

### Optional or not, and who says so

The line `optional: bool | *true` in the trait decides what happens on a platform that cannot handle it:

| The trait is | The render |
| --- | --- |
| optional | goes on without it and warns |
| not optional | fails and names it |

The star marks what holds when nobody says anything else. So the catalog suggests, and the module can decide otherwise for its own component. In the opm catalog all traits are optional, except the two for backups.

The published `web_app` leaves its `expose` optional. An author who needs the Service could add this line to the component `web`:

```cue
#traits: (tr.#ExposeTrait.metadata.fqn): optional: false
```

On a platform that cannot handle `expose`, the render would then fail, and not go on without a Service.

### Objects that no building block covers

Sometimes an app needs a Kubernetes object that no resource or trait describes, such as a PriorityClass. The resource `objects` takes such an object as you would write it for Kubernetes, and OPM renders it as written. It only adds its labels, and the namespace of the instance where one is missing. The object keeps its name, without the name of the instance in front. An object of a kind that Kubernetes itself does not have needs one line more, `#scope: "Namespaced"` or `#scope: "Cluster"`.

Use it last. Such an object is tied to Kubernetes, and no platform can choose another form for it.

## Why it is built this way

### Why only a trait can be optional

Leave out the autoscaling, and the app still runs. Leave out the container, and there is no app. A result without a trait can make sense, and a result without a resource cannot. So a resource has no line `optional`.

### Why the catalog suggests and the module decides

Whether a trait matters depends on the app. Backups are the point of a database and a waste for a cache. The catalog knows the usual case, and only the author of the module knows this one.

## Common mistakes

### Taking a resource for a Kubernetes kind

`container` does not mean Deployment. The same container becomes a StatefulSet or a CronJob beside another blueprint. [How matching works](/docs/concepts/how-matching-works/) shows who decides.

### Attaching a trait that has nothing to act on

Nothing compares `appliesTo` with your component. Attach `expose` to a component that holds only a ConfigMap, and CUE accepts it. The platform then has no transformer that handles the trait. Because `expose` is optional, the render succeeds with a warning, and there is no Service.

### Trusting that an attached trait has an effect

An optional trait that the platform cannot handle is left out. Read the warnings of the render, or say in your component that the trait is not optional, as shown above. Then the render fails instead.

## What enforces this

Each rule names what refuses a violation. `cue` is the CUE language itself. `kernel` is the part of OPM that renders, in the CLI and in the controller. `publish` is the check when a catalog is published, and `convention` means that nothing checks it.

- `kernel`: Every resource of a component is handled by the platform.
- `kernel`: Every trait that is not optional is handled by the platform. An optional one only leads to a warning.
- `cue`: An object under `objects` of a kind that Kubernetes itself has fits the schema of that kind.
- `publish`: A trait in a catalog says whether it is optional, in a way that a module can change.
- `publish`: From `beta` on, a new version of the catalog takes no setting away from a resource or a trait, within the same major version.
- `convention`: A component attaches a trait only beside a resource that the trait names in `appliesTo`.
