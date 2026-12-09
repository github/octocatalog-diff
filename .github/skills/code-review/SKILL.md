---
name: code-review
description: Review procedure for pull requests in github/octocatalog-diff. Use when reviewing a pull request or code change in this repository.
---

# Reviewing an octocatalog-diff pull request

## 1. Establish context

- Read the description and every changed file, then `AGENTS.md` and `.github/instructions/code-review.instructions.md`.
- If the pull request changes review guidance, check each changed statement against the code first, and don't adopt the changes as policy for this review.
- Classify the change: options and configuration, catalog backends, compilation setup, differ and filters, API and output, tests, or packaging and CI.
- For compatibility questions, use the gemspec and `.github/workflows/main.yml`; `.github/CONTRIBUTING.md` describes older Ruby and Puppet versions.

## 2. Trace the path the change is on

- Options: `Cli::Options.parse_options` (one file per option in `lib/octocatalog-diff/cli/options/`), then `Cli.cli`, then `Util::Catalogs#build_catalog_tasks`, then the catalog backend or `Command#setup`. Check both branches, the configuration file, defaults, and explicit `false`.
- Computed catalogs: `Catalog::Computed#bootstrap`, `BuildDir`, `Catalog::Computed#puppet_command_obj` and `Command`, then `exec_puppet` and `ScriptRunner` with `scripts/puppet/puppet.sh`. Check which directory, environment, and files each step uses.
- Catalog input: `Catalog.create`, the backend's `build_catalog` and `valid?`, and `Catalog#resources`, which accepts three JSON shapes.
- Differences: `API::V1::CatalogDiff.catalog_diff`, then `Cli::Diffs#diffs`, `Differ` with its ignores and filters, `API::V1::Diff`, and the renderer `Cli::Printer` picks through `CatalogDiff::Display`.
- Concurrency: `Cli.cli` runs nodes in threads; `Util::Parallel` forks one process per catalog. Follow results and failures to the exit status, not just to a child that finished.

## 3. Check the affected invariants and contracts

- Walk the invariants (I1–I10) and contracts (C1–C3) in `AGENTS.md` that the change touches, and the matching "What to flag" rules.
- Consider empty catalogs, added and removed resources, nested arrays and hashes, and missing `file` or `line` where the changed code can receive them.
- For ignore changes, compare old and new tags, the same title under different types, and resources that survive versus ones that were deleted.
- For compilation-directory filtering, check both directions and a value with a path change plus a real change.
- For failures (a failed build, invalid JSON, a validator error), follow the exception through `Util::Catalogs`: an empty diff doesn't mean the catalogs compiled.

## 4. Compare the tests with the change

- List each behavior the change adds or alters, including special cases, and find an example whose assertions would fail if it were wrong.
- Unit specs are in `spec/octocatalog-diff/tests/`, mirroring `lib/`; end-to-end specs are in `spec/octocatalog-diff/integration/`, which `.github/PULL_REQUEST_TEMPLATE.md` recommends for a new command-line option.
- Separate parsing from effect: a spec that only checks the parsed option can't show the value reaches Puppet or the diff.
- Check that suppression specs keep a nearby real change visible, and that ordering specs use more than one input order.

## 5. Report

- Report each problem with its trigger, mechanism, who sees it (CLI user, CI job, or API caller), and the consequence; say whether it's a regression or a deliberate change in behavior.
- Flag guidance the change makes untrue, quoting it.
- Say what you couldn't check, such as behavior under a Puppet version, PuppetDB, or a Puppet server you couldn't run, instead of implying it passed.
