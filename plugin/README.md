# NotQED plugin

**A proof that builds is not yet a proof of what you think it proves.**

This folder is the NotQED plugin for Claude Code. It holds seven skills, all text:

| Skill | What it does |
|---|---|
| `notqed` | audits AI-written Lean 4 proofs: valid, on the three classical axioms only, and saying what their names claim |
| `notqed-formalize` | turns a rule in one sentence into a Lean model and statement, the sentence kept verbatim above it |
| `notqed-prove` | fills the `sorry`s without ever changing the statement |
| `notqed-checkpoint` | the read-only mechanical gate before a commit |
| `notqed-sorry-provenance` | was it really proved, and where does an unexpected axiom come from |
| `notqed-lean-setup` | a working Lean and Mathlib project for a newcomer, installing nothing without a yes |
| `notqed-mathlib-style` | Mathlib naming and style conventions, for reference |

Install, in a Claude Code session:

```text
/plugin marketplace add agentum-cloud/notqed
/plugin install notqed@notqed
```

The review, its five questions and the defect patterns work with this plugin alone. The two optional scripts,
`check-axioms` and `check-kernel`, are not part of the plugin: they live in the `scripts/` folder of the NotQED
repository, https://github.com/agentum-cloud/notqed, and the skills use them only from a clone you make yourself.

The full README, the worked example, the evidence and the limits are in that repository. License: Apache-2.0, see
[`LICENSE`](LICENSE).
