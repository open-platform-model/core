# Upgrade from core 1.1.0 to 1.2.0

Release 1.2.0 of `opmodel.dev/core` reshapes the schema on the same module path and major (`@v1`). It breaks consumers of 1.1.0. A pin of `v1.1.0` keeps resolving, so you can stay on 1.1.0 until you are ready. The note has one section per reader, then the values that change without an edit, then the new definitions. A change that hits two readers appears once, in the first section it hits.

## Module authors

### Module paths need a major

`#ModulePathType` now requires the suffix `@vN`. It applies to `#Module.metadata.modulePath`, `#Catalog.metadata.modulePath` and each `#Platform.#registry` key. The old type refused any `@`, so no value passes both versions.

```cue
// 1.1.0
metadata: modulePath: "example.com/modules"
// 1.2.0
metadata: modulePath: "example.com/modules/mymod@v1"
```

What to do: write the complete module path with its major. Use `#PackagePathType` (the old regex) for a path inside a module.

### `#ModuleFQNType`, `#CatalogFQNType` and `#KebabToSnake` are removed

A reference to one, such as `core.#ModuleFQNType`, fails with "undefined field".

What to do: use `#ModulePathType` for module and catalog identity. Write a local helper for kebab to snake.

### `#Module` `metadata.name` is snake_case

The name no longer allows hyphens. The label value `module.opmodel.dev/name` follows the name, so it changes on every rendered object.

```cue
// 1.1.0
metadata: name: "my-mod"
// 1.2.0
metadata: name: "my_mod"
```

What to do: rename the module. Update any selector or alert that matches `module.opmodel.dev/name`.

### The last path segment must equal the module name

With name `mymod` and path `example.com/modules/other@v1`, evaluation fails with a conflict on `_leaf`.

What to do: end `modulePath` with `/<name>@vN`, as in the first example.

### `#Module` `metadata.nameSnakeCase` and `metadata.#definitionName` are removed

A read of either field fails with "undefined field". The name is already snake_case.

```cue
import (
	"strings"
	core "opmodel.dev/core@v1"
)

// 1.1.0
pascal: metadata.#definitionName
// 1.2.0
pascal: (core.#KebabToPascal & {"in": strings.Replace(metadata.name, "_", "-", -1)}).out
```

What to do: read `metadata.name` instead of `nameSnakeCase`. For a Pascal name, replace `_` with `-` first. `#KebabToPascal` splits on `-` only.

### `#LabelWorkloadType` is removed

Core no longer names a matching label key.

What to do: write the string `core.opmodel.dev/workload-type` yourself, or take it from your catalog.

### Attachment map keys must equal the member `metadata.fqn`

`#ResourceMap`, `#TraitMap` and `#BlueprintMap` back `#Component.#resources`, `#traits` and `#blueprints`. In 1.1.0 they took any key.

```cue
// 1.1.0
#resources: container: res.#Container
// 1.2.0
#resources: (res.#Container.metadata.fqn): res.#Container
```

What to do: key each attachment by its `metadata.fqn`. Or embed a catalog wrapper that already does.

### `#Component` `metadata.resourceName` is incomplete without an instance

The default now reads `#instance.name`. A bare `#Component`, or a `#Module` that no `#ModuleInstance` wraps, leaves `metadata.resourceName`, `#names.resourceName` and `#names.dns.short` incomplete. `cue eval -c` of a module on its own still passes. A read of these fields fails where it passed in 1.1.0: for example a regular field that reads `#ctx.components.<id>.dns.short`, or a bare `#Component` value.

What to do: wrap the module in a `#ModuleInstance` before you read these fields. Or set `resourceName` yourself. See also "Values that change without an edit".

## Catalog authors

Read "Module paths need a major" first. It covers `#Catalog.metadata.modulePath`.

### Member paths use the registry path, without the major

A catalog that writes `"\(id.ModulePath)/resources"` breaks once `ModulePath` carries `@v1`. `#PackagePathType` refuses `opmodel.dev/catalogs/opm@v1/resources`.

What to do: build member paths from the major-free registry path (`#IdentityPackage.RegistryPath`). For a transformer, `kindPrefix.transformers` is the complete path. For a contract, append `/<apiVersion>`, as in "A contract `modulePath` carries the apiVersion".

### `metadata.version` becomes `catalogVersion`

This applies to `#Resource`, `#Trait`, `#Blueprint` and `#ComponentTransformer`. The new field is required. A value that sets `version` fails with "field not allowed". Inside a `#Catalog`, the transformer stamp writes `catalogVersion`.

```cue
// 1.1.0
metadata: version: "1.0.0"
// 1.2.0
metadata: catalogVersion: "1.0.0"
```

What to do: rename the field on every primitive and transformer.

### `metadata.fqn` is authored, required and has a new form

In 1.1.0 core computed it as `<modulePath>/<name>@<version>`. In 1.2.0 you write it. A resource, trait or blueprint uses `@<apiVersion>` (`#ContractFQNType`). A transformer keeps the semver form (`#ImplFQNType`). A semver fqn on a contract is refused. A transformer without an fqn fails with "field is required but not present".

```cue
// 1.1.0 (computed)
// 1.2.0
metadata: fqn: "opmodel.dev/catalogs/opm/resources/container@v1beta1"
// 1.2.0, transformer
metadata: fqn: "p/transformers/deployment@1.0.0"
```

What to do: write `<registryPath>/<kind>/<name>@<apiVersion>` on each contract. Write `<registryPath>/transformers/<name>@<catalogVersion>` on each transformer.

### `metadata.apiVersion` is required on contracts

`#Resource`, `#Trait` and `#Blueprint` need `apiVersion`, such as `v1`, `v1beta1` or `v1alpha2`.

```cue
// 1.1.0
metadata: name: "container"
// 1.2.0
metadata: {name: "container", apiVersion: "v1beta1"}
```

What to do: state the contract level on every primitive.

### A contract `modulePath` carries the apiVersion

`#Resource` alone accepts the flat form `<registryPath>/<kind>`. The `#Catalog` stamps for `#resources`, `#traits` and `#blueprints` refuse it with a conflict.

```cue
// 1.1.0
modulePath: "opmodel.dev/catalogs/opm/resources"
// 1.2.0
modulePath: "opmodel.dev/catalogs/opm/resources/v1beta1"
```

What to do: write `<registryPath>/<kind>/<apiVersion>`.

### `#Trait.optional` needs a default

The field is `optional: bool` with no default. A concrete check reports "incomplete value bool". A render that reads `optional` of every attached trait refuses such a trait.

```cue
// 1.1.0 (no such field)
// 1.2.0
optional: bool | *true
```

What to do: state a default, `bool | *true` or `bool | *false`. Do not state a concrete value. The publish check refuses one.

### `#ComponentTransformer` `metadata.#definitionName` is removed

A read fails with "undefined field". It stays on `#Resource`, `#Trait` and `#Blueprint`.

What to do: compute the name where you need it.

### Transformer match keys use the contract form

The keys of `requiredResources`, `optionalResources`, `requiredTraits` and `optionalTraits` were `#FQNType` (semver). They are now `#ContractFQNType`.

```cue
// 1.1.0
requiredResources: "p/resources/container@1.0.0": _
// 1.2.0
requiredResources: "p/resources/container@v1beta1": _
```

What to do: use the `@vN` form that matches each contract fqn.

See also "Matching reads `matchLabels`" below. It changes where a catalog puts its match keys.

## Platform authors

### `#Subscription` and `filter` are removed

`#Subscription` and `#SubscriptionFilter` no longer exist. Setting `filter` fails with "field not allowed". The `cue.mod` import now selects the catalog version.

What to do: delete `filter`, and delete any reference to the two types.

### A `#registry` entry carries the imported catalog

Values of `#registry` are now `#CatalogEntry`. The catalog's own `metadata.modulePath` must equal the registry key. A mismatch is a conflict.

**No check catches an entry without `#catalog`.** Such an entry passes `cue vet -c`. It derives no transformers and no contracts. Only a concrete read of the entry fails, with "required field missing: version". A 1.1.0 platform that only adds the major to its keys loses all its transformers without an error.

```cue
// 1.1.0
#registry: "opmodel.dev/catalogs/opm": {}
// 1.2.0
#registry: "opmodel.dev/catalogs/opm@v1": #catalog: opm
```

What to do: import the catalog package, add it to the `cue.mod` dependencies of the platform module, and set `#catalog` on every entry, disabled entries (`enable: false`) included. The key is its module path with the major.

### `#composedTransformers` is derived and closed

A platform no longer fills it. A fill with a key that the registry does not derive fails with "field not allowed". A fill with a derived key is accepted and has no effect.

```cue
// 1.1.0
#composedTransformers: "p/transformers/a@1.0.0": _
// 1.2.0 (derived from the enabled registry entries)
```

What to do: delete the fill. A runtime reads the derived value.

### `#Platform.#matchers` is removed

What to do: read the derived `#contracts` instead.

## Authors of a runtime or a tool that loads core

Read the Platform authors section first. The `#registry`, `#composedTransformers` and `#matchers` changes apply to you too: you no longer fill `#composedTransformers`.

### `#transform` projects its own context

`#transform.#context` now takes `#moduleInstanceMetadata` and `#componentMetadata` from the two inputs `#moduleInstance` and `#component`. A runtime built for 1.1.0 never filled `#moduleInstance`. On 1.2.0 it fails: the label fold reads `#moduleInstance.metadata` and finds an incomplete value.

```cue
// 1.1.0
#context: {#moduleInstanceMetadata: {fqn: "example.com/modules/mymod:1.0.0"}, #componentMetadata: name: "web"}
// 1.2.0
#transform: {#moduleInstance: instance, #component: comp, #context: #runtimeName: "opm-cli"}
```

What to do: fill `#moduleInstance` with the whole instance value, definitions kept. Fill `#component` with the component as evaluated. Fill only `#context.#runtimeName`.

If you still fill the other `#context` blocks with different values, `cue vet` reports a conflict at once. A fill with the same values is fine. For the changed meaning of `fqn` and `name`, see "What `#TransformerContext` carries".

### Where `optional` is read

If your render reads `#Trait.optional`, it needs a concrete value. See "`#Trait.optional` needs a default".

## Values that change without an edit

These compile. They compute a different value. Check each one.

### `resourceName` default

The default was the component name. It is now `<instance name>-<component name>`. It feeds `#names.resourceName` and `#names.dns.short`, `.local` and `.fqdn`. With instance `app` and component `web`, `resourceName` goes from `web` to `app-web`, and `fqdn` from `web.ns.svc.cluster.local` to `app-web.ns.svc.cluster.local`. The 63-rune limit on the default is gone. An explicit `resourceName` still works, and the accepted set is wider (dots, 253 runes).

What to check: any value your module computes from `#ctx.components.<id>.dns.*` or `#names`. For the first-party catalog `opmodel.dev/catalogs/opm`, rendered names do not move, because its transformers do not read `metadata.resourceName`. Whether another renderer's output moves is not verified. The default is also incomplete without an instance (see Module authors).

### Module `metadata.fqn` and `metadata.uuid`

The fqn was `<path>/<name>:<version>`. It is now the module path with its major. The uuid is the SHA1 of the fqn, so it changes once. It stays the same across releases in one major and changes on a major bump.

What to check: anything that reads the label `module.opmodel.dev/uuid`, and any stored uuid.

### Instance `metadata.uuid`

The input string is different, so every existing instance gets a new uuid. The new `metadata.fqn` is `<registryPath>:<name>:<namespace>`. The uuid no longer moves on upgrade. The label `module-instance.opmodel.dev/uuid` carries it.

What to check: a runtime that compares this label on live objects to decide ownership must accept both the old and the new uuid during the first upgrade. Otherwise a delete can be skipped with no error. This was not run against a controller.

### Matching reads `matchLabels`

In 1.1.0 a runtime matched `requiredLabels` against the component `metadata.labels`. In 1.2.0 `#Component.matchLabels` is the union of the `matchLabels` of its primitives, and `#ComponentTransformer.requiredLabels` selects on it. A component cannot author `matchLabels`. `#TransformerContext` does not render `matchLabels`, so the label no longer reaches output through it.

```cue
// 1.1.0, on a component wrapper
metadata: labels: "core.opmodel.dev/workload-type": "stateless"
// 1.2.0, on the primitive or workload blueprint
matchLabels: "core.opmodel.dev/workload-type": "stateless"
```

What to check: a 1.1.0 catalog that keeps the key in `metadata.labels` no longer matches. Move the key to `matchLabels` on the resource and on each workload blueprint. A transformer that reads the key from `#component.metadata.labels` must read `#component.matchLabels`. A module that set the label on a component to steer matching loses that route. Selectors built from `#context.componentLabels` change if the key leaves `metadata.labels`. A Deployment selector cannot be changed in place. This effect was not run on a cluster.

### `#Catalog.metadata.fqn`

It was `<modulePath>@<version>`. It is now the module path with its major, with no version.

What to check: any code that reads the catalog fqn.

### Catalog transformer stamp

The stamped `modulePath` is `<registryPath>/transformers` with the major removed. The visible string is the same as in 1.1.0, because 1.1.0 paths had no major. The stamped key is now `catalogVersion`.

What to check: any code that reads the stamped version key.

### What `#TransformerContext` carries

`#moduleInstanceMetadata.fqn` was filled with the module fqn, such as `example.com/modules/mymod:1.0.0`. It is now the instance fqn, `<registryPath>:<name>:<namespace>`. `#componentMetadata.name` was the key in the components map. It is now `#component.metadata.name`. A component whose name differs from its key gets different values for `app.kubernetes.io/name` and `app.kubernetes.io/instance`.

What to check: any transformer that reads these two fields, and any selector built from those labels. The first-party catalog `opmodel.dev/catalogs/opm` has no transformer that reads the instance fqn, version or uuid. Third-party catalogs are not checked.

## New in 1.2.0

- Types: `#ObjectNameType`, `#ServiceNameType`, `#PackagePathType`, `#APIVersionType`, `#APIVersionGated`, `#ArtifactRef`, `#ContractFQNType`, `#ImplFQNType`. `#FQNType` now accepts both fqn forms.
- `#IdentityPackage` and `#CatalogMemberFQNGate`, and `#TraitOptionalGate`.
- `#Module`: `metadata.registryPath`, `initValues?`. `#ModuleInstance`: `metadata.fqn`.
- `#Component`: `matchLabels`.
- `#Resource`, `#Trait`, `#Blueprint`: `matchLabels?`, `#nameConstraint`. `#Resource` and `#Trait`: `fulfilment`, default `"catalog"`.
- `#Catalog`: `#resources`, `#traits`, `#blueprints`, `provides`.
- Definitions `#CatalogEntry` and `#ContractInventory`. `#Platform`: `#contracts`.
- `#ComponentNames.resourceName` accepts `#ObjectNameType`.
