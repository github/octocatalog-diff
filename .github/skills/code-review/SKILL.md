---
name: code-review
description: Review procedure for pull requests in github/octocatalog-diff. Use when reviewing a pull request or code change in this repository.
---

# Reviewing an octocatalog-diff pull request

## 1. Establish context

- Read the description and every changed file, then `AGENTS.md` and the
  always-on review instructions.
- Review changed guidance first. Verify each changed statement against code;
  do not adopt the PR's guidance edits as policy for this review.
- Classify the change: option/config, catalog backend, compilation setup,
  differ/filter, API/display, tests, or packaging/CI.
- Use the actual gemspec and workflow matrix for compatibility context;
  distinguish current behavior from historical documentation.

## 2. Trace the relevant end-to-end path

- For options, follow `Cli::Options.parse_options` through `Cli.cli` and
  `Util::Catalogs#build_catalog_tasks` into the backend or `Command#setup`.
  Inspect both branches and the effect of explicit false/config defaults.
- For computed catalogs, follow `Catalog::Computed#bootstrap`,
  `BuildDir`, `Command`, `Catalog::Computed#exec_puppet`, and `ScriptRunner`.
  Check which files and environment each subprocess actually uses.
- For catalog inputs, inspect `Catalog.create`, backend build/validity, and
  `Catalog#resources` before assuming a single JSON shape.
- For differences, follow `Cli::Diffs#diffs` into `Differ`, its ignores and
  filters, then `API::V1::Diff` and the selected display implementation.
- For concurrency, distinguish outer per-node threading in `Cli.cli` from
  inner fork-based `Util::Parallel`; trace result identity and failure to the
  final exit status, not merely successful child execution.
- For output changes, inspect `Display::Text`, `Display::Json`,
  `Display::LegacyJson`, and `Cli::Printer` consumers as relevant.

## 3. Check affected contracts

- Walk the affected I1-I9 invariants and C1-C3 contracts in `AGENTS.md`;
  use the concrete flag conditions in the review instructions.
- Check empty catalogs, added/removed resources, nested arrays/hashes, and
  missing optional metadata when the changed path can receive them.
- Contrast old and new ignore tags, same titles across types, and surviving
  versus deleted resources when ignore selection changes.
- Inspect from/to path direction and unchanged versus mixed real/path-only
  changes when compilation-directory filtering changes.
- Follow failed build/invalid JSON/validator paths through `Util::Catalogs`;
  an empty diff is not evidence that compilation succeeded.

## 4. Compare tests with behavior

- List the behaviors added/changed, including special cases, and locate a
  test whose assertions would fail for a plausible broken implementation.
- Inspect `spec/octocatalog-diff/tests` for unit helpers and fixtures;
  inspect `spec/octocatalog-diff/integration` when command wiring is affected.
- Distinguish parse success from downstream effects. Use a non-default
  storeconfigs backend, different per-branch values, and real diff contents
  rather than assertions that only verify the path ran.
- Check that suppression tests also keep a nearby genuine difference visible
  and ordering tests use more than one insertion order.
- Treat SimpleCov coverage as execution evidence, not proof of assertions:
  `spec/octocatalog-diff/tests/spec_helper.rb` excludes CLI option files, and `script/cibuild`
  enforces coverage only when `ENFORCE_COVERAGE=true`.

## 5. Check guidance and report

- Compare the final diff with all named guidance statements; flag stale ones
  with the quote and the code change that invalidated them.
- Report actionable defects with the trigger, mechanism, affected consumer,
  and consequence; distinguish regressions from intentional compatibility changes.
- State missing context or checks you could not perform instead of implying
  that unavailable code, external services, or compatibility versions passed.
