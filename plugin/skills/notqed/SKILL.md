---
name: notqed
description: Audit Lean 4 proofs written or changed by an AI before trusting them. Use when a Lean theorem, model or law was just written, when someone says a property is "proved in Lean", or before pushing Lean code. It checks that a proof is valid, that it rests on the three classical axioms only, and, the part that matters most, that it says what its name claims (not vacuous, not a tautology, not true only because the model is too weak).
---

# Lean proof audit

A Lean proof that builds, with no `sorry` and only the three classical axioms, is valid. It is not necessarily
meaningful. The defects that reviews of AI-written proofs have found so far were of the second kind (see `ledger/` in
https://github.com/agentum-cloud/notqed): the theorem is true and proved, and says less than its name and docstring
claim. A build does not catch this. A kernel replay does not catch it. Only a reader who attacks the statement does.

Run the mechanical checks first, because they are cheap. Then do the review, because that is where the defects are.

## Skills and hand-off order

The skills of this plugin take a rule from a sentence to an audited proof. All of them are text only. They are meant to
run in this order, and the audit is never run by the author of the proofs.

| Step | Skill | Who | Output |
|---|---|---|---|
| 0 | `notqed-lean-setup` | assistant, with the user's yes | a working Lean and Mathlib project |
| 1 | `notqed-formalize` | writer | model and theorem statements, the user's sentence verbatim above each |
| 2 | `notqed-prove` | writer | proofs; the headers are not touched |
| 3 | `notqed-checkpoint` | writer | the mechanical gate (section 1 below), no commit |
| 4 | this file, sections 2 and 3 | a fresh reader | verdict and plain-words report |
| 5 | fixes | writer | a too-weak statement goes back to step 1, never edited in step 2 |

Helpers: `notqed-sorry-provenance` (was it proved, where does an axiom come from) and
`notqed-mathlib-style` (conventions, reference only). A build with no `sorry` and the standard axioms shows a
proof is valid. It does not show the theorem is meaningful.

## 1. Mechanical checks (seconds)

The scripts `check-axioms` and `check-kernel` are not part of this plugin. They live in the NotQED repository
(https://github.com/agentum-cloud/notqed, folder `scripts/`), and `<notqed>` below is the user's clone of it. If there
is none, ask the user for its path, or tell them to clone it themselves; never clone or download it on your own.
Everything else in this skill works without them: the build, the grep and, above all, the review in section 2.

From the Lake project root:

```sh
lake build                                             # every proof compiles
grep -rnE '\bsorry\b|\badmit\b|native_decide' <SourceDir>   # nothing in proofs
<notqed>/scripts/check-axioms <RootModule> <Root>      # every theorem rests on the three classical axioms only
<notqed>/scripts/check-kernel origin/main <SourceDir>  # changed modules replayed by leanchecker in a fresh process
```

- `check-axioms` walks the axioms reachable from all theorems in the modules under the root in one shared traversal. It
  fails on an `axiom`, a `sorryAx` and the `Lean.ofReduceBool` that `native_decide` leaves behind, and names each
  offender. It sees `theorem` declarations only: a `sorry` or `native_decide` in an `example` or a `def` is for the
  grep.
- `check-kernel` runs `leanchecker`, which ships with the toolchain, so it needs nothing installed. It replays the
  compiled environment in a fresh process: the same kernel code run again outside the elaborator, not a second
  implementation. Replaying a whole library with Mathlib takes minutes, so replay only the modules that changed and run
  `<notqed>/scripts/check-kernel all <dir>` nightly.
- These two checks guard against tampering and stray axioms. They say nothing about meaning.
- They must not fail open: an unknown ref, a failing listing, an odd path, a directory that does not exist, holds no
  module or lies outside the project stops them with a non-zero exit. They print how many theorems or modules they
  checked, and a diff that changes no module says so in words. A green result that checked nothing is a defect (pattern
  13).

If a check fails on an axiom and you need to know where it comes from, or whether a green build admitted a failed proof,
use the `notqed-sorry-provenance` skill.

## 2. Review (the part that finds defects)

Give the review to a reader who did not write the proofs, with the files and the claim, never with your conclusion.
Read `${CLAUDE_SKILL_DIR}/references/audit-protocol.md` for the questions and
`${CLAUDE_SKILL_DIR}/references/defect-patterns.md` for the shapes that recur.
Do not run builds in a checkout another agent is committing to: read by commit with `git show <sha>:<path>`.

For every theorem the reviewer answers, with `file:line`:

1. **Vacuity.** Show a concrete state or value that satisfies every hypothesis. If none exists, or the only one is the
   trivial one, the theorem is empty.
2. **Tautology.** Is the conclusion true by the definition of the thing it is about (a definition that already
   conjoins the property)? Then the theorem restates the definition.
3. **Negative control.** Is there a weakened variant that must fail, and does it fail for the stated reason and not a
   different trivial one? A control whose conclusion is also true for the correct case controls nothing.
4. **Claim against statement.** Read the name and the docstring. Does the statement deliver all of it? An actor, a
   result, an event, a time, a failure mode that the model does not contain is a claim the proof cannot support.
5. **What the world must guarantee.** List every hypothesis that is true only if the surrounding system makes it true
   (unique ids, atomic commit, one transaction). Each one is a task for the implementation and a test for its
   conformance. A proof with an unlisted assumption is a proof of a different system.

A verdict is MERGE or DO NOT MERGE, findings ranked, each with a concrete counterexample or a fix. No praise and no
restatement of what the code does.

## 3. After the review

- Fix by the root, not by the symptom: when a theorem is too weak, strengthen the model (add the actor, the output,
  the id counter) instead of weakening the name.
- If a law cannot be stated honestly, rename it to what it proves. A true theorem with a modest name beats an
  impressive name over a weak statement.
- Record the assumptions the proof makes about the real system where the implementer will read them.
- Re-run section 1, then ask the same reviewer to check the fixes by commit.

## Limits

- This audits proofs, not programs. A proved model does not prove the code that implements it. Generate test cases from
  the model and make the code reproduce each one.
- Nothing here proves Lean itself consistent. `check-kernel` runs the same kernel again. Separate implementations of
  the kernel, such as `nanoda` and `lean4lean`, would reduce the trust placed in one implementation without removing
  it; NotQED does not run them.
