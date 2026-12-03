# Design note: the semantic model of Flow-LD (JSON-LD, framing, hierarchical names)

*Draft for discussion. Started 2026-12-02; updated 2026-12-03. Target: Flow-LD 0.6 ("flows as linked data" in the [roadmap](../ROADMAP.md)). Nothing here is normative yet.*

**Decided so far:**
- Let bindings are **explicit `fl:Binding` nodes** (2026-12-03). §4 has the reasons.
- **`id` is the component identifier**, the local name from which the naming step derives a component's IRI. **`name` is used only for bindings**: the name a Let binds, and the name a Get reads. So **Get's `input_id` becomes `name`** (a change to the language, see §4.1). In RDF the two uses of `name` map to different properties: `fl:name` on a Binding, `fl:input_name` on a Get (2026-12-03).
- **Format values are vocabulary items**: `fl:auto`, `fl:json`, `fl:text`, instances of a class `fl:Format` in the vocabulary (2026-12-03).
- **No version history during the prototype phase**: one current context, frame and JSON Schema, each at an unversioned address, replaced when the language changes. A context per minor version (`context/X.Y`) comes later, once the language stabilizes (2026-12-03).

## 1. The question

Flow-LD flows are JSON documents. The goal is that they are also linked data, with:

1. **a definite RDF interpretation** of every flow, so that flows can be published, queried, linked and described with provenance;
2. **a standard JSON form**, so that tools working at the JSON level (jq filters, engines, JSON Schema) keep working, predictably, without an RDF library;
3. **referenceable components**: a component of a flow (a step, a binding) has an IRI. This is what the "transparent model" requirement needs (take a published pipeline and replace or specialize one component without copying it). It is also what run provenance and, later, functions and modules (0.5) need.

Two ways to get there were considered: plain JSON-LD 1.1 (a context plus a frame), and Schema SALAD, which CWL uses and whose implicit hierarchical naming is attractive. This note tests the first, compares it with the second, and proposes a combination.

## 2. Plain JSON-LD 1.1: what works (tested)

A JSON-LD 1.1 context gives most of today's flow format an RDF reading. It was tested with [pyld](https://github.com/digitalbazaar/pyld), a JSON-LD 1.1 processor (expansion to N-Quads, then back to JSON with a frame), with Turtle output by [rdflib](https://github.com/RDFLib/rdflib).

| Flow-LD | JSON-LD 1.1 mechanism | RDF |
|---|---|---|
| `"type": "Cascade"` | `type` → `@type`, values against `@vocab` | `rdf:type fl:Cascade` |
| other fields (`cmd`, `filter_code`, `parallel`, ...) | `@vocab` | `fl:cmd "..."`, `fl:parallel true`, ... |
| `name` of a Get (today `input_id`) | a **type-scoped context** on `Get` maps `name` to its own property | `fl:input_name "x"` |
| `filter_ref`, `flow_ref`, `location` | `"@type": "@id"`: resolved against the document IRI. This is exactly the spec's rule that relative paths are relative to the flow document's directory | `fl:filter_ref <file:///proj/flows/filters/f.jq>` |
| `data` (Constant), `error` (Error): any JSON value | `"@type": "@json"` (JSON literal) | `"{\"a\":[1,2]}"^^rdf:JSON` |
| `subflows`, `cases`: order matters | `"@container": "@list"` | `rdf:List` |
| `format: "json"`, `input_format` | `"@type": "@vocab"`: the values are vocabulary items | `fl:format fl:json` |
| `assign` of a Let: an object keyed by names | JSON-LD 1.1's **property-based index map** (`"@container": "@index", "@index": "name"`) would put the name on the bound flow itself (`[a fl:Constant ; fl:name "x"]`). **Not adopted**: see §4 for the binding nodes | — |

Back from RDF, a frame (`{"@id": <document IRI>, "@embed": "@always"}`) compacted with the document as `base` gives back the original JSON, relative paths included.

**What plain JSON-LD does not give:**

- **No names for components.** Every nested flow is a blank node. A component cannot be referenced from outside the document, which defeats goal 3.
- **No closed-world validation.** A JSON-LD processor silently drops fields that the context does not define, while the spec makes a flow with an unknown field invalid. Validation stays with JSON Schema (on the JSON form), and possibly SHACL (on the RDF form).
- **The root must be identified** for framing to find it: the root flow is the document, `@id: ""`.
- **JSON literals are canonicalized** (RFC 8785, JCS): keys are sorted and numbers normalized (tested: `1.0` becomes `1`, `1e3` becomes `1000`). Equal as jq values, but not byte-identical.
- **A Get's name stays a string.** It names a binding by lexical scope, which JSON-LD cannot express as a link.

## 3. What Schema SALAD adds

From the [Schema SALAD v1.2 specification](https://www.commonwl.org/v1.2/SchemaSalad.html) (read 2026-12-02; the v1.0 page for `refScope` and `$mixin`):

- **Identifier resolution** (§3.2). A scheme-less identifier without `#` is relative to the parent's identifier: under a document `http://example.com/base`, `one` becomes `…/base#one`, and `two` nested under it `…/base#one/two`. `subscope` can insert an extra segment. *This is the implicit hierarchical naming.* Duplicate absolute identifiers in a document are an error.
- **Identifier maps** (§3.7, `mapSubject`/`mapPredicate`). An object keyed by names stands for a list of objects, each with the key in a given field. For object values, the key goes on the object itself, the same effect as JSON-LD 1.1's property-based index maps.
- **Link resolution with `refScope`.** A reference is resolved by searching successive parent scopes. This is close to how a Get's name and future function references are resolved.
- **Type DSL** (`string?`, `File[]`), **`secondaryFilesDSL`**: CWL-specific shorthand.
- **Directives:** `$base`, `$namespaces`, `$schemas`, `$graph`, `$import` (load and preprocess another document), `$include` (insert text). `$mixin` was removed in v1.2.
- **Relationship to JSON-LD:** a SALAD document is plain JSON/YAML, not JSON-LD. Preprocessing resolves names and links to absolute IRIs, and the schema generates a JSON-LD context and RDF schema. In practice this means the `schema-salad` Python tooling.

## 4. Proposal: one model, two forms, a small naming step

1. **Authoring form = Flow-LD JSON**, the normative syntax, validated with JSON Schema. It gains one optional field: **`id`, the component identifier** of any flow, a local name.
2. **Linked-data form = authoring form + the standard context + a small, fully specified, deterministic step `to_linked`.** The step:
   - **names components hierarchically** (SALAD's identifier resolution):
     - the root flow is the document (`@id: ""`);
     - a flow with `id: "n"` gets `#n` under the document, `#p/n` under its nearest named ancestor `#p`;
     - two components with the same IRI make the flow invalid (as in SALAD);
   - **turns each Let's `assign` map into `fl:Binding` nodes** (`fl:name`, `fl:value`), linked from the Let with `fl:binding`:
     - the bindings of a **named** Let are named after their keys (`#p/x`), and a bound flow with its own `id` is named under its binding (`#p/x/n`);
     - the bindings of an unnamed Let stay anonymous, so that two unnamed Lets binding the same name cannot collide.
3. **Canonical JSON from RDF = framing + `from_linked`.** Frame from the document IRI and compact against the document base, which brings relative paths back. Then `from_linked` folds the bindings back into `assign` maps, drops the IRIs the step derived, and turns the others back into local `id`s.

**Why binding nodes.** With the property-indexed map of §2, the name of a binding is a property of the bound flow. That conflates two things: the flow, which computes a value, and the binding, which gives that value a name within one Let. It breaks as soon as a flow can be shared by IRI (modules and functions, 0.5): binding the same flow as `x` in one Let and `z` in another would give it two names. With binding nodes:
- the name belongs to the binding;
- the flow stays reusable;
- a resolved Get (question 2) can point to the binding that provides the value.

JSON-LD alone cannot create the intermediate node from the current `"assign": {"x": F}` shape. But the naming step rewrites the document anyway, so the JSON format does not change.

**Why `id` is not aliased to `@id` in the context:** a JSON-LD processor would then resolve `"id": "load"` against the document base (`…/flows/load`), not hierarchically. Implicit naming is not JSON-LD semantics, which is why SALAD preprocesses. So the authoring form keeps `id` as a local name, and `to_linked` writes `@id`.

**Kept from SALAD:** hierarchical identifiers (and the duplicate rule); later, perhaps `refScope`-like resolution for a Get's `name` and for `FunctionCall` references (0.5).
**Not taken:** the type DSL and the schema language (types are JSON Schema, and SHACL for RDF); `$import`/`$include` (Flow-LD composes with `Exec` and, later, modules); the dependency on SALAD's Python tooling.

### 4.1 Changes to the language (0.6)

| Change | Why | Affects |
|---|---|---|
| Every flow may have an optional **`id`** (a string, the component identifier). Engines ignore it when running flows | Today a field the operator does not define makes a flow invalid, so `id` must be allowed explicitly | spec, JSON Schema, engines (validation), conformance suite |
| **Get: `input_id` → `name`** (`{"type": "Get", "name": "x"}`) | `id` now means component identifier; the field holds a binding name | spec, engines, conformance suite, `flow-ld-jq` (`get(name)`), flows using Get |
| No other change: `assign` keeps its shape | The binding nodes exist only in the linked-data form | — |

Both are breaking, as D11 allows in 0.x.

**Where it lives:**

| Piece | Repository | Published at |
|---|---|---|
| Vocabulary (operators, `Binding` and `Format` as classes, fields as properties, the format values) | `flow-ld-spec` | `https://w3id.org/flow-ld/ns#` |
| Context (current only, no history for now) | `flow-ld-spec` | `https://w3id.org/flow-ld/context` |
| Frame (current only) | `flow-ld-spec` | `https://w3id.org/flow-ld/frame` |
| JSON Schema (current only) | `flow-ld-spec` | `https://w3id.org/flow-ld/schema/flow.json` |
| `to_linked` and `from_linked` | `flow-ld-jq` (in jq, so that JSON-level tools need no RDF library) | — |

During the prototype phase these addresses always serve the latest version, so a document that refers to the context can change meaning when the language changes. That is the trade-off D11 accepts. Later, one context per minor version (`context/X.Y`, likewise for the frame and schema) will give each version a stable meaning, while the unversioned addresses keep pointing to the latest.
| Conformance cases: flow → expected N-Quads (compared after RDF canonicalization) and → canonical JSON | `flow-ld-spec` `tests/` | — |

### Prototype (tested)

The context for the linked-data form:

```json
{
  "@context": {
    "@version": 1.1,
    "@vocab": "https://w3id.org/flow-ld/ns#",
    "type": "@type",
    "data": {
      "@type": "@json"
    },
    "error": {
      "@type": "@json"
    },
    "subflows": {
      "@container": "@list"
    },
    "cases": {
      "@container": "@list"
    },
    "binding": {
      "@container": "@set"
    },
    "filter_ref": {
      "@type": "@id"
    },
    "flow_ref": {
      "@type": "@id"
    },
    "location": {
      "@type": "@id"
    },
    "format": {
      "@type": "@vocab"
    },
    "input_format": {
      "@type": "@vocab"
    },
    "Get": {
      "@id": "Get",
      "@context": {
        "name": "input_name"
      }
    }
  }
}
```

`to_linked`:

```jq
# to_linked: authoring form -> linked-data form (prototype)
# - hierarchical names, after Schema SALAD's identifier resolution: a flow's
#   "id" is a local name, resolved against its nearest named ancestor
#   ("#n" under the document, "#p/n" deeper); the root flow is the document;
# - each Let's "assign" map becomes a list of Binding nodes {name, value};
#   the bindings of a named Let are named "#let/name", those of an unnamed
#   Let stay anonymous;
# - local "id"s become JSON-LD "@id"s.
def name($parent; $is_root):
  if type == "object" then
    (if $is_root then ""
     elif (has("id") and .id != "") then (if $parent == "" then "#" + .id else $parent + "/" + .id end)
     else null end) as $own
    | ($own // $parent) as $p
    | (if $own != null then .id = $own else . end)
    | (if .type == "Let" and (.assign | type) == "object" then
         .binding = [.assign | to_entries[]
                     | {type: "Binding", name: .key, value: .value}
                       + (if $own != null then {id: .key} else {} end)]
         | del(.assign)
       else . end)
    | with_entries(if .key == "id" then . else .value |= name($p; false) end)
  elif type == "array" then map(name($parent; false))
  else . end;
name(""; true)
| walk(if type == "object" and has("id") then (.["@id"] = .id | del(.id)) else . end)
```

`from_linked`, applied to the framed JSON:

```jq
# from_linked: framed linked-data form -> authoring form (prototype)
# Folds Binding nodes back into "assign" maps, drops the document's own id
# and the derived binding ids, and turns flow IRIs back into local names.
def local($parent):
  if type == "object" then
    (.["@id"] // null) as $id
    | (if $id == null or $id == "" or ($id | test("^[^#]*$")) then $parent else $id end) as $p
    | (if $id == null then .
       elif ($id | test("^[^#]*$")) then del(.["@id"])                  # the document itself
       else del(.["@id"]) | .id = ($id | ltrimstr(if $parent == "" then "#" else $parent + "/" end)) end)
    | (if .type == "Let" and has("binding") then
         .assign = ([.binding[] | (.["@id"] // $p) as $bp | {key: .name, value: (.value | local($bp))}] | from_entries)
         | del(.binding)
       else . end)
    | with_entries(if .key == "id" or .key == "@id" or .key == "assign" then . else .value |= local($p) end)
  elif type == "array" then map(local($parent))
  else . end;
local("")
```

Tested round trip (with Get's field already renamed `name`), for four flows: `to_linked`, then the context, then N-Quads (pyld), then framing, then `from_linked`. The result equals the original in all four. The flows:
- a root Let with two bindings;
- a Cascade with an unnamed and a named Let;
- two unnamed sibling Lets binding the same name;
- a named Let whose binding holds a flow with its own `id`, and another binding holding an unnamed Let.

## 5. Example

```json
{"type": "Cascade", "subflows": [
  {"id": "load", "type": "Let",
   "assign": {
     "y": {"id": "f", "type": "Fetch", "location": "data.json"},
     "z": {"type": "Let", "assign": {"w": {"type": "Constant", "data": 3}},
           "subflow": {"type": "Get", "name": "w"}}},
   "subflow": {"type": "Get", "name": "y"}}]}
```

In `file:///proj/flows/main.json`, generated with pyld and rdflib (IRIs shortened to `<#…>`):

```turtle
@base <file:///proj/flows/main.json> .
@prefix fl: <https://w3id.org/flow-ld/ns#> .
@prefix rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#> .

<> a fl:Cascade ;
    fl:subflows ( <#load> ) .

<#load> a fl:Let ;
    fl:binding <#load/y>, <#load/z> ;
    fl:subflow [ a fl:Get ; fl:input_name "y" ] .

<#load/y> a fl:Binding ;
    fl:name "y" ;
    fl:value <#load/y/f> .

<#load/y/f> a fl:Fetch ;
    fl:location <file:///proj/flows/data.json> .

<#load/z> a fl:Binding ;
    fl:name "z" ;
    fl:value [ a fl:Let ;
            fl:binding [ a fl:Binding ;
                    fl:name "w" ;
                    fl:value [ a fl:Constant ; fl:data "3"^^rdf:JSON ] ] ;
            fl:subflow [ a fl:Get ; fl:input_name "w" ] ] .
```

Points to note:
- `load` is named, so its bindings are named too: `#load/y`, `#load/z`.
- The flow bound to `y` has its own `id`, so it is named under its binding: `#load/y/f`.
- The Let bound to `z` has no `id`, so it and its binding `w` stay anonymous.
- `location` is resolved against the document.
- A Binding's `name` is `fl:name`; a Get's `name` is `fl:input_name`.

## 6. Consequence for the w3id registration

The pending `w3id.org/flow-ld/` pull request covers the landing page and the specification. The vocabulary, context, frame and schema paths above can be added with a **second** pull request when 0.6 publishes those files. w3id reviewers check that targets resolve, and the layout in §4 does not conflict with the redirects already prepared. **The first pull request does not need to wait for this design.** But the layout should be agreed now, so that `/flow-ld/ns`, `/flow-ld/context`, `/flow-ld/frame` and `/flow-ld/schema/` stay free for it (and, later, their versioned forms `/flow-ld/context/X.Y` and so on).

## 7. Open questions

1. **Which components get names:** only those with an explicit `id` (plus the bindings of named Lets), as proposed? Or also positional names for every component? Positional names are complete, but change whenever a flow is edited.
2. **Resolving a Get's `name`:** keep it only a plain scope name (`fl:input_name`), or also resolve it (SALAD's `refScope`) to the IRI of the **binding** it reads (`fl:input <#load/y>`), when that binding is named?
3. **Which RDF list representation** for `subflows`: `rdf:List`, as JSON-LD gives, or an indexed representation that is easier to query in SPARQL? (Bindings are unordered, as in the spec, so they are a plain set.)
