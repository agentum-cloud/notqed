# Security policy

## Reporting a vulnerability

Report it privately through GitHub's private vulnerability reporting: open the repository's **Security** tab and choose
**Report a vulnerability**. Please do not open a public issue for it.

## Scope

- The scripts `scripts/check-axioms`, `scripts/check-kernel` and `scripts/notqed-ledger`, which run on the user's
  machine.
- Any skill text in `plugin/` that could make an assistant run, fetch or install something the user did not ask for.

## Out of scope

A proof that the review missed, a theorem that passed and says less than its name, is not a security issue. Report it
as a normal issue, with the counterexample template.
