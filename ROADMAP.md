# Roadmap

Tentative. Versions are 0.x, so each one may change the language
incompatibly (see the README).

| Version | Expected content |
|---|---|
| 0.3 | Rename from async-jq (done). Same operators as 0.2 |
| 0.4 | Functions and modules (`FunctionCall`, already reserved); module references (e.g. to jqpm packages) and remote resources (URLs) for `Fetch` and `Exec`; declared interfaces (named, typed inputs and outputs, with JSON Schema); formats `lines`, `json_seq`, `bytes`; JSON Schema of flows |
| 0.5 | Flows as linked data: a JSON-LD context and a vocabulary (`https://w3id.org/flow-ld/ns#`); functions with several implementations, roles, adapters between formats |
| later | Stateful components (e.g. stores updated by the flow); streams and temporal data; propagation of changes as deltas; SHACL-based interfaces |

Optimizations (e.g. merging consecutive jq steps into one jq program) are not
part of the language: they are flow-to-flow transformations, developed in
[`flow-ld/jq`](https://github.com/flow-ld/jq).
