# Roadmap

Tentative. Versions are 0.x, so each one may change the language
incompatibly (see the README).

| Version | Expected content |
|---|---|
| 0.3 | Rename from async-jq (done). Same operators as 0.2 |
| 0.4 | The filter context (`base`, named inputs) becomes part of the specification; the jq library moves to a separate package, `flow-ld-jq` (done) |
| 0.5 | Functions and modules (`FunctionCall`, already reserved); module references (e.g. to jqpm packages) and remote resources (URLs) for `Fetch` and `Exec`; declared interfaces (named, typed inputs and outputs, with JSON Schema); formats `lines`, `json_seq`, `bytes`; JSON Schema of flows |
| 0.6 | Flows as linked data (design note: [`design/semantic-model.md`](design/semantic-model.md)): a JSON-LD context and a vocabulary (`https://w3id.org/flow-ld/ns#`); functions with several implementations, roles, adapters between formats |
| later | Stateful components (e.g. stores updated by the flow); streams and temporal data; propagation of changes as deltas; SHACL-based interfaces |

Optimizations (e.g. merging consecutive jq steps into one jq program) are not
part of the language: they are flow-to-flow transformations, to be developed
separately.
