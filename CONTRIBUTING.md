# Contributing to NotQED

## What helps most

- **A counterexample**: a theorem that NotQED's review passed, yet says less than its name claims. Open an issue with
  the Lean, using the counterexample template.
- **A new defect shape**, in generic words, with a minimal Lean case that builds and shows it, for
  [`defect-patterns.md`](plugin/skills/notqed/references/defect-patterns.md).
- **A corpus case** under [`benchmarks/corpus/`](benchmarks/corpus/), with its `truth.json` (the ground truth); see
  [`benchmarks/README.md`](benchmarks/README.md).
- **A bug in a script**: a command, its output and its exit code.

## Run the checks

From the repository root:

```sh
scripts/test-check-kernel.sh
ledger/test.sh
benchmarks/check-corpus.sh
```

The first two need `bash`, `git` and `python3` only. The corpus check also needs a Lean 4 toolchain. When `plugin/`
changes, also run:

```sh
claude plugin validate plugin --strict --profile directory
```

A change to a script comes with a test that fails without it, as `scripts/test-check-kernel.sh` and `ledger/test.sh` do.

## Rules

- `plugin/` holds only Markdown, JSON, PNG and `LICENSE`. The plugin directory refuses scripts and other files there.
  Scripts go in `scripts/`.
- Write defect patterns and corpus cases in generic words: no project, company or person names.
- Commit messages have a plain, imperative subject, such as `Add a corpus case for a vacuous hypothesis`.

## License

Contributions are accepted under the Apache License 2.0, the license of this repository (inbound = outbound). There is
no contributor license agreement.

## Code of Conduct

This project follows the [Contributor Covenant 2.1](CODE_OF_CONDUCT.md). Report unacceptable behavior to
charlie@agentum.cloud.
