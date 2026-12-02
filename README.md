# Flow-LD specification

**Flow-LD** is a language for dataflow pipelines written as JSON documents
(*flows*): their building blocks run shell commands, read and write files,
evaluate [jq](https://jqlang.github.io/jq/) filters and run other flows,
including flows computed at run time. The plan is for flows to also be
linked data (a JSON-LD context and vocabulary are planned, see
[`ROADMAP.md`](ROADMAP.md)).

This repository contains:

- [`SPEC.md`](SPEC.md): the specification, i.e. the flow format and its
  meaning, independent of any implementation;
- [`tests/`](tests/): the **conformance suite**, usable to check any engine;
- [`ROADMAP.md`](ROADMAP.md): what the next versions are expected to add.

Engines:

- [`flow-ld-shell`](https://github.com/flow-ld/flow-ld-shell): POSIX `sh` and jq.

Library for writing filters and flows in jq:

- [`flow-ld-jq`](https://github.com/flow-ld/flow-ld-jq): path resolution, named
  inputs and flow constructors, built on the filter context defined by the
  specification.

## Running the conformance suite

The suite needs a POSIX `sh` and [jq](https://jqlang.github.io/jq/) 1.7, and
runs an engine command that accepts the options described in `tests/run.sh`
(including `--envelope`):

```bash
FLOW_LD=/path/to/flow-ld tests/run.sh          # all the cases
FLOW_LD=/path/to/flow-ld tests/run.sh parallel # the cases whose name contains "parallel"
```

`FLOW_LD` defaults to `flow-ld` on the `PATH`. The cases are in
`tests/cases.json` (the format is described in `tests/run.sh`). Other projects
can run their own cases with the same runner by setting `FLOW_LD_CASES` to
the directory holding their `cases.json` (as `flow-ld-jq` does).

The repository is also a [jqpm](https://github.com/miguel76/jqpm) package
providing the suite as the command `flow-ld-conformance`, so an engine can pin
the suite of a given specification version:

```bash
jqpm add flow-ld/flow-ld-spec@^0.4.0
FLOW_LD=bin/flow-ld jq_modules/.bin/flow-ld-conformance
```

## Versions

Each specification version is a tag (`v0.4.0`, ...). The suite in a tag
checks that version. Engines state which version they implement and run the
suite of that tag.

Flow-LD is at 0.x versions: until 1.0, **backward compatibility is not
guaranteed**. Any version may change the flow format or the filter context, and the
forms it replaces are not kept.

## History

Flow-LD was called async-jq up to version 0.2. The specification and the
suite were developed in the engine repository (`miguel76/async-jq-shell`, now
[`flow-ld-shell`](https://github.com/flow-ld/flow-ld-shell)) and moved here, with
their history, at version 0.3. In 0.4 the jq library moved out of the
specification and the engine, to [`flow-ld-jq`](https://github.com/flow-ld/flow-ld-jq).

## License

- The specification text and the rest of the documentation: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) (see [`LICENSE`](LICENSE)).
- The code and test material (`tests/` and `site/`): MIT (see [`LICENSE-MIT`](LICENSE-MIT)).

Releases up to v0.3.0 were published under GPL-2.0.
