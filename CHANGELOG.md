# Changelog

All notable changes to NotQED are listed here. The format follows [Keep a
Changelog](https://keepachangelog.com/en/1.1.0/), and the version is the plugin's version in
`plugin/.claude-plugin/plugin.json`.

## [Unreleased]

### Added

- `CHANGELOG.md`, `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md` (Contributor Covenant 2.1), issue and pull request templates, and a `.gitignore`.

## [0.2.0] - 2026-12-21

### Changed

- The plugin is now the [`plugin/`](plugin/) folder, which holds text only: Markdown, JSON, the icon and `LICENSE`. The
  marketplace lists `./plugin`, and the repository root is no longer a plugin.
- `SKILL.md` and its `references/` moved to `plugin/skills/notqed/`, and the six helper skills to `plugin/skills/`.
- The scripts `check-axioms` and `check-kernel` are not part of the plugin. The skills use them from a clone of this
  repository, ask for its path, and never clone or download it themselves.
- Install without the plugin system: clone the repository anywhere, then link `plugin/skills/*` into
  `~/.claude/skills/`.
- Commands that fetch and run code are described in words in `docs/SCRIPT-REVIEW.md`, and `notqed-formalize` no longer
  suggests `#eval`.

### Added

- A plugin icon (source in `docs/brand/icon.svg`) and a description for the marketplace.

## [0.1.0] - 2026-12-21

First public release.

### Added

- The `notqed` skill, six helper skills, the scripts `check-axioms` and `check-kernel`, the findings ledger and the
  benchmark corpus.
- The README: a worked example compiled with Lean 4.35.0, real script output, the ledger numbers with their limits,
  and three diagrams in `docs/diagrams/`.
- A Claude Code plugin and marketplace: `/plugin install notqed@notqed`.
- `scripts/test-check-kernel.sh`, which tests `check-kernel` without Lean.

### Fixed

- `check-kernel` fails closed: a directory that does not exist, holds no module or lies outside the project stops it,
  and a diff that changes no module says so instead of reporting a count. It lists paths from the current directory, so
  a Lake project in a subdirectory of its repository works.
- `leanchecker` is no longer called an independent checker: it replays the environment with the same kernel in a fresh
  process.

[Unreleased]: https://github.com/agentum-cloud/notqed/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/agentum-cloud/notqed/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/agentum-cloud/notqed/releases/tag/v0.1.0
