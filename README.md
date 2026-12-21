# NotQED

**A proof that builds is not yet a proof of what you think it proves.**

- For Claude Code users: a skill that makes your assistant audit the Lean it writes. A skill is a folder of Markdown
  instructions that the assistant reads when a task matches it.
- For Lean users: two bash scripts and five review questions. No AI is needed.

## How it works

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/diagrams/how-it-works-dark.svg">
  <img src="docs/diagrams/how-it-works-light.svg" alt="How NotQED audits an AI-written Lean proof. The proof goes through three mechanical checks of validity: lake build, check-axioms and check-kernel. lake build catches a step that does not check but lets sorry through as a warning. check-axioms catches sorry, extra axioms and native_decide in a theorem; a grep of the source finds them anywhere else. check-kernel catches a tampered environment. None of the three checks meaning. Then a fresh reader, not the author, asks whether the theorem says what its name claims, with five questions: vacuity, tautology, negative control, name against statement, and what the world must guarantee. That catches a true theorem that says less than its name, and misses whatever the reader misses. The verdict is MERGE or DO NOT MERGE with a counterexample per finding, kept in ledger/. On DO NOT MERGE the model is strengthened or the theorem renamed, and every step runs again.">
</picture>

The mechanical checks say that a proof is valid. Only the review asks whether the theorem means what its name says.
In this README, the *model* is the set of Lean definitions that describe your system, not the AI.

## Example: green, and empty

```lean
structure Account where
  balance : Nat

def withdraw (a : Account) (n : Nat) : Account :=
  ⟨a.balance - n⟩

/-- Withdrawing never overdraws the account. -/
theorem withdraw_never_overdraws (a : Account) (n : Nat) :
    0 ≤ (withdraw a n).balance :=
  Nat.zero_le _

-- Withdraw 5 from a balance of 1: the account keeps 0 and the 5 is paid out anyway.
example : (withdraw ⟨1⟩ 5).balance + 5 ≠ 1 := by decide
```

`lake build` is green. `check-axioms` prints `4 theorems rest on propext, Classical.choice and Quot.sound only` (the
count includes lemmas Lean generates, such as `Account.mk.injEq`). `check-kernel` replays the module. Yet the theorem
says nothing about withdrawals: its proof never unfolds `withdraw`, because `0 ≤ n` holds for every natural number.
Subtraction on `Nat` stops at 0, so the model pays out 5 from a balance of 1, and the last line proves it with
`decide`. Two of the review's questions catch it. The conclusion is true by the definition of `Nat` (question 2,
tautology): any `withdraw` at all, even one that always returns `⟨0⟩`, satisfies it. And the statement does not deliver
what the name claims (question 4).

The fix lets the model refuse. Three theorems pin it down: a withdrawal above the balance is refused, one within it is
accepted, and an accepted one pays out exactly. A `withdraw` that always refuses fails the second:

```lean
structure Account where
  balance : Nat

def withdraw (a : Account) (n : Nat) : Option Account :=
  if n ≤ a.balance then some ⟨a.balance - n⟩ else none

/-- A withdrawal larger than the balance is refused. -/
theorem withdraw_refuses_overdraft (a : Account) (n : Nat) (h : a.balance < n) :
    withdraw a n = none := by
  simp [withdraw]; omega

/-- A withdrawal within the balance is accepted, and leaves the rest. -/
theorem withdraw_accepts_within_balance (a : Account) (n : Nat) (h : n ≤ a.balance) :
    withdraw a n = some ⟨a.balance - n⟩ := by
  simp [withdraw, h]

/-- An accepted withdrawal pays out exactly `n`. -/
theorem withdraw_pays_exactly (a a' : Account) (n : Nat) (h : withdraw a n = some a') :
    a'.balance + n = a.balance := by
  unfold withdraw at h
  split at h
  · cases h; simp; omega
  · cases h

-- One concrete withdrawal, accepted.
example : withdraw ⟨10⟩ 3 = some ⟨7⟩ := rfl
```

Both versions were compiled with Lean 4.35.0 and core only, as two modules `Example.Before` and `Example.After`.

## Quickstart: Claude Code

As a plugin (NotQED and its six helper skills, all text), in a Claude Code session:

```text
/plugin marketplace add agentum-cloud/notqed
/plugin install notqed@notqed
```

To pin a release, add the marketplace as `agentum-cloud/notqed#v0.2.0`. The plugin is the [`plugin/`](plugin/) folder
and holds text only. The two scripts, `check-axioms` and `check-kernel`, are not in it: the skills use them from a
clone of this repository, ask you for its path, and never fetch it themselves. The review and its five questions work
without them.

Or, without the plugin system, clone the repository anywhere and link its skills into `~/.claude/skills/`. The clone
also gives you the scripts:

```sh
git clone https://github.com/agentum-cloud/notqed ~/notqed
```

```sh
for s in ~/notqed/plugin/skills/*/; do ln -sfn "${s%/}" ~/.claude/skills/"$(basename "$s")"; done
```

For one project only, link them into that project's `.claude/skills/` instead. The assistant loads a skill when it
judges that the skill's description matches the task; NotQED's says "when a Lean theorem, model or law was just
written", so it usually loads by itself. To run it on demand, type:

```text
Audit the Lean proofs changed since origin/main with the notqed skill. Give the review to a subagent that did not write them.
```

You get the results of the mechanical checks (the scripts only if you have a clone), then a verdict (MERGE or DO NOT
MERGE) and the findings ranked by severity, each with a counterexample or a fix.

Codex and other assistants that read an `AGENTS.md`: put the repository anywhere in your project and add

```markdown
When a Lean proof is written or changed, follow notqed/plugin/skills/notqed/SKILL.md before calling it done.
```

## Quickstart: no AI

You need a Lean 4 toolchain that ships `leanchecker` (tried with 4.35.0), Lake, `git` and `bash`; `python3` for the
ledger report and the corpus check. The scripts live in the NotQED clone and run from your Lake project's root:

```sh
NOTQED=~/notqed                                    # where you cloned https://github.com/agentum-cloud/notqed
lake build
grep -rnE '\bsorry\b|\badmit\b|native_decide' MyLib   # prints nothing when no proof uses them
$NOTQED/scripts/check-axioms MyLib                 # <module to import> [<root of the modules to audit>]
$NOTQED/scripts/check-kernel origin/main MyLib     # replays the modules under MyLib/ changed since origin/main
$NOTQED/scripts/check-kernel all MyLib             # replays every module under MyLib/, for a nightly run
```

- The `grep` finds `sorry`, `admit` and `native_decide` anywhere in the source, including in an `example` or a `def`,
  which `check-axioms` does not see.
- `check-axioms` imports the module you name and checks every `theorem` in the modules under the root (the second
  argument, which defaults to the first). It fails on any axiom other than `propext`, `Classical.choice` and
  `Quot.sound`: an `axiom` of your own, `sorryAx` (what `sorry` leaves) or `Lean.ofReduceBool` (what `native_decide`
  leaves).
- `check-kernel` replays the compiled environment in a fresh process with `leanchecker` (the tool also known as
  lean4checker). That is the same kernel code run again, not a second implementation. It replays what `lake build`
  compiled, so run it after the build. It stops on a missing directory, one with no module, or an unknown ref, and when
  a diff changes no module it says so instead of counting.

On the example above:

```text
$ $NOTQED/scripts/check-axioms Example.Before Example
4 theorems rest on propext, Classical.choice and Quot.sound only
$ $NOTQED/scripts/check-axioms Example.After Example
8 theorems rest on propext, Classical.choice and Quot.sound only
$ $NOTQED/scripts/check-kernel all Example
check-kernel: 2 modules replayed by leanchecker
$ $NOTQED/scripts/check-kernel HEAD Example
check-kernel: no module under Example changed since HEAD; nothing replayed
$ $NOTQED/scripts/check-kernel HEAD Exmaple
check-kernel: not a directory: Exmaple
(exit 2)
```

Then give the changed files to a reviewer who did not write them (a colleague, or a second AI session that gets only
the files and the claim), with the five questions below and the brief in
[`audit-protocol.md`](plugin/skills/notqed/references/audit-protocol.md).

## The five questions

Short forms; the full text is in section 2 of
[`SKILL.md`](plugin/skills/notqed/SKILL.md#2-review-the-part-that-finds-defects). The reviewer answers each, for every
theorem, with `file:line`.

1. **Vacuity.** Show a concrete state or value that satisfies every hypothesis.
2. **Tautology.** Is the conclusion true by the definition of the thing it is about?
3. **Negative control.** Is there a deliberately weakened variant that must fail, and does it fail for the stated
   reason?
4. **Claim against statement.** Does the statement deliver everything the name and the docstring claim?
5. **What the world must guarantee.** Which hypotheses hold only if the surrounding system makes them hold?

The answer is a verdict, MERGE or DO NOT MERGE, and findings ranked, each with a counterexample or a fix.

## A green build is not a meaningful theorem

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/diagrams/green-is-not-meaningful-dark.svg">
  <img src="docs/diagrams/green-is-not-meaningful-light.svg" alt="Nested sets, not to scale. Inside the files whose lake build is green are those whose theorems rest only on propext, Classical.choice and Quot.sound; check-axioms tells them apart, and a grep of the source finds sorry and native_decide outside theorems, since sorry, an axiom and native_decide still build green. Inside those are the valid ones, which the kernel replays in a fresh process; check-kernel catches an environment changed by meta code. Inside those, smaller still, are the theorems that say what their names claim. Between valid and meaningful lie the defect shapes: no state satisfies the hypotheses, the definition already contains the conclusion, the model has no actor, output or clock, every safety theorem holds at fuel zero, the negative control also holds for the correct case, and a proof over the rationals of code that uses integer division. Only a reader who attacks the statement can tell which side a theorem is on.">
</picture>

Shapes seen so far, in one project (all of them in
[`defect-patterns.md`](plugin/skills/notqed/references/defect-patterns.md), each with its fix):

| Shape | What it looks like |
|---|---|
| The model lacks the thing | a theorem about "who may do what", in a model with no actor |
| The definition already holds the theorem | "the extension refines the base", where the extension is defined as the base plus extra rules |
| The hypothesis fits only the identity | a substitution lemma whose only instance replaces a module with itself |
| The control controls nothing | a negative control that is also true for the correct case |
| Fuel makes everything hold | with fuel (a step counter) at zero the evaluator refuses everything, so every safety theorem holds |
| Two orderings, no bridge | a version order and a contract order, with nothing mapping one to the other |
| Idealised arithmetic | a split proved over the rationals, implemented with integer division |
| A check that fails open | a script that reports success when its file listing failed or listed nothing |

## Evidence, and what is not yet shown

The [`ledger/`](ledger/README.md) is a log of confirmed review findings. `scripts/notqed-ledger ledger/findings.jsonl`
ends with:

```text
totals: 45 findings in 9 rounds; blocks-merge=13, fix-before-use=23, record=9; fixed=36, accepted-as-limit=9, disputed-by-author-and-reviewer-agreed=0
```

That is 45 confirmed findings in 9 review rounds of one project; 13 blocked a merge. Each finding names a pattern from
[`defect-patterns.md`](plugin/skills/notqed/references/defect-patterns.md) or a new one, and none of those is an invalid
proof. The report's `by pattern` line shows 10 findings under patterns 8, 9, 12, 14 and 15, which are about the
assumptions, reports, checkers, tests and design rules around the proofs rather than a theorem's statement. The
reviewers were AI agents. No row was logged live: 33 were reconstructed afterwards from review messages, 12 were logged
from them the same day. A round with no finding leaves no row, so the counts have no denominator and do not say what the
reviews missed.

[`benchmarks/`](benchmarks/README.md) holds 30 seeded-defect Lean cases and 5 mutants with ground truth;
`benchmarks/check-corpus.sh` compiles all 35. No benchmark has been run. The held-out cases are in this public
repository, so they are held out from tuning only.

## What is in the box

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/diagrams/skills-dark.svg">
  <img src="docs/diagrams/skills-light.svg" alt="Where the skills hand off. A rule in one sentence comes from the user. The writer, the assistant that proves, runs lean-setup, formalize, prove and checkpoint, helped by mathlib-style next to formalize and prove, and by sorry-provenance next to checkpoint. A failed check goes back to prove. A fresh reader, never the author, runs the notqed review with the five questions and gives a verdict with findings. MERGE ends the cycle. On DO NOT MERGE a too-weak statement goes back to formalize, and is never weakened in prove.">
</picture>

| Path | What it is |
|---|---|
| [`plugin/`](plugin/) | the Claude Code plugin, text only: seven skills (the diagram above) and their references |
| [`plugin/skills/notqed/SKILL.md`](plugin/skills/notqed/SKILL.md) | the entry point an assistant reads: when to run, the checks, the review, the limits |
| [`.claude-plugin/marketplace.json`](.claude-plugin/marketplace.json) | the marketplace that lists the plugin (`/plugin install notqed@notqed`) |
| [`scripts/check-axioms`](scripts/check-axioms) | fails if a theorem under the root rests on an axiom other than the three |
| [`scripts/check-kernel`](scripts/check-kernel) | replays changed modules with `leanchecker`; fails when it would check nothing. Tested by `scripts/test-check-kernel.sh` |
| [`plugin/skills/notqed/references/`](plugin/skills/notqed/references/) | `audit-protocol.md`: how to brief a reviewer, what a finding looks like, how to settle a disagreement; `defect-patterns.md`: the defect shapes, with the fix for each |
| [`ledger/`](ledger/README.md), [`scripts/notqed-ledger`](scripts/notqed-ledger) | the findings log and a read-only report over it; `ledger/test.sh` checks it |
| [`benchmarks/`](benchmarks/README.md) | seeded-defect cases with ground truth, for a benchmark not yet run |
| [`docs/diagrams/`](docs/diagrams/) | the Graphviz sources of these diagrams; `render.sh` redraws them |
| [`NOTICE`](NOTICE), [`licenses/`](licenses/), [`docs/SCRIPT-REVIEW.md`](docs/SCRIPT-REVIEW.md) | what was taken from upstream, under which license, and what was left out after a security review |

## Built on

The skills in [`plugin/skills/`](plugin/skills/) are NotQED's own text, rewritten from three open-source projects. No
upstream file is copied and no upstream script is shipped; the only scripts here are `check-axioms` and `check-kernel`.
What came from where, and how each file was changed, is in [`NOTICE`](NOTICE).

| Upstream | License | What NotQED took from it |
|---|---|---|
| [cameronfreer/lean4-skills](https://github.com/cameronfreer/lean4-skills) | MIT | the shape of formalize, prove and checkpoint, and the Mathlib style guide. Made read-only, with the statement rules made absolute |
| [leanprover/skills](https://github.com/leanprover/skills) | Apache-2.0 | the proving method of `lean-proof`, and the Mathlib review, PR and build conventions |
| [vince-gonzalez/gonzalgo](https://github.com/vince-gonzalez/gonzalgo) | Apache-2.0 | the three outcomes of a failed proof, and how to read what a proof rests on |

Where NotQED differs: lean4-skills'
[`SKILL.md`](https://github.com/cameronfreer/lean4-skills/blob/main/plugins/lean4/skills/lean4/SKILL.md) says "if it
compiles with no sorries and standard axioms only, the proof is sound". NotQED calls such a proof valid, and leaves its
meaning to the review. Upstream checkpoints commit; NotQED's does not.

Optional, external, not used by NotQED:

- [lean-lsp-mcp](https://github.com/oOo0oOo/lean-lsp-mcp) (MIT), an MCP server for fast Lean feedback. Its `lean_verify`
  also scans the source for `unsafe` and `@[implemented_by]`, which NotQED does not.
- [leanscreen](https://github.com/ibrahimmian36/leanscreen) (FSL-1.1-Apache-2.0, source available, not open source), a
  statement screen for maths.

Install any of these only if you choose to, from their own pages, with a pinned version, after reading what they do.

## Limits

- It audits proofs, not programs. A proved model does not prove the code that implements it. Generate test cases from
  the model and make the code reproduce each one.
- The mechanical checks guard against tampering and stray axioms. They say nothing about meaning.
- Nothing here proves Lean itself consistent. `check-kernel` runs the same kernel again. Separate implementations of
  the kernel, such as `nanoda` and `lean4lean` (the 4.35.0 toolchain ships both), would reduce the trust placed in one
  implementation without removing it; NotQED does not run them.
- The review is only as good as the reader. Use one that has not seen the author's reasoning.

## Contributing

The most useful contributions show NotQED wrong or incomplete:

- **A counterexample**: a theorem that passes the scripts and a review with the five questions, yet says less than its
  name. Open an issue with the Lean.
- **A new defect shape**, in generic words, with its fix, for
  [`defect-patterns.md`](plugin/skills/notqed/references/defect-patterns.md).
- **A corpus case** for [`benchmarks/corpus/`](benchmarks/corpus/), with its `truth.json`; `benchmarks/check-corpus.sh`
  must pass.

A change to a script comes with a test that fails without it, as `scripts/test-check-kernel.sh` and `ledger/test.sh` do.
How to run the checks and the rules for `plugin/` are in [`CONTRIBUTING.md`](CONTRIBUTING.md). Report a security issue
privately, as [`SECURITY.md`](SECURITY.md) says. Everyone taking part follows the [Code of Conduct](CODE_OF_CONDUCT.md).

## Changelog

What changed in each release is in [`CHANGELOG.md`](CHANGELOG.md).

## License

Apache-2.0, see [`LICENSE`](LICENSE).
