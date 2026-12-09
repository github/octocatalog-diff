---
applyTo: "**"
excludeAgent: "cloud-agent"
---

# Code review guidance for github/octocatalog-diff

Use the `code-review` skill in `.github/skills/code-review/` for the procedure. If that skill, `AGENTS.md`, or a file it points to isn't available to you, say so in the review instead of reviewing as if it were.

## What to flag

For each finding, name the input that triggers it, the mechanism, and what a user or API caller would see. The invariants (I1–I10) and contracts (C1–C3) referred to below are in `AGENTS.md`.

- **R1: Lost explicit options.** Flag changes in `Cli.cli` that fill options with `||=` or a truthiness test, or merge configuration-file options or `DEFAULT_OPTIONS` over values already set: an explicit `false` would be turned back on, and the `--no-…` vetoes would stop removing configured values (I1).
- **R2: Crossed branch options.** Flag routing in `Util::Catalogs#build_catalog_tasks` that gives one catalog the other branch's `from_*` or `to_*` value, and option code where a global flag overwrites a branch-specific value (plain `=` where `option_globally_or_per_branch_string` uses `||=`), so the result depends on flag order (I2).
- **R3: Wrong resource identity or array order.** Flag `Differ` normalization that stops keying `File` resources by `parameters['path']`, treats a truthy non-boolean `exported` as exported, or sorts or de-duplicates parameter arrays other than `notify`, `subscribe`, and `tag`: real changes disappear or show up as remove-and-add noise (I3). In `lib/octocatalog-diff/catalog-diff/filter/`, flag a `filtered?` that compares arrays, nested ones included, regardless of order: filters run inside `Differ#catdiff`, so a hidden reordering also turns exit status 2 into 0.
- **R4: Stale ignore tags.** Flag changes to `Differ#ignore_tags` that let a from-catalog tag ignore a resource that still exists in the to catalog, or that match resources by title alone across types (I4).
- **R5: Masking that leaks or hides.** Flag moving sensitive-parameter masking out of `Differ#cleanse_parameters_hash` into one renderer, which leaves the other formats and API callers with raw values, or replacing masked values with a constant, which hides real changes (I5).
- **R6: Compilation leaving its sandbox.** Flag changes to `BuildDir`, `Command#setup`, or `Catalog::Computed` that compile against a different environment or directory than the one `BuildDir` prepared, modify the user's own Hiera, ENC, or fact files instead of the temporary copies, or drop the `catalog` `cache: json` route that keeps compiled catalogs out of PuppetDB (I6).
- **R7: Lost parallel results.** Flag collecting `Util::Parallel` results in completion order, treating a `nil` status as success, or reporting a killed sibling's `IncompleteTask` instead of the real failure (I7).
- **R8: Overbroad path suppression.** Flag changes to `Filter::CompilationDir` that suppress a change because a value contains a temporary path, rather than because old and new are equal once each side's own compilation directory is stripped (I8).
- **R9: Unstable text output.** Flag text rendering ordered by input or completion order, or by a sort key that can tie for distinct items, at the resource level or for nested hash keys (I9).
- **R10: Broken diff objects or JSON.** Flag changes to `API::V1::Diff`, `Display::Json`, or `Display::LegacyJson` that swap old and new values or locations, stop treating `!` as a change, or rename or remove the documented methods, the `json` output's keys, or the raw array positions `legacy_json` emits, without saying so in the pull request (C2).
- **R11: Wrong exit status.** Flag code that returns 0 after a catalog failure or when any node has differences, or that rescues a catalog error into an empty diff (C1).
- **R12: Puppet options that don't arrive.** Flag options that are parsed but never reach the code that uses them (`Command#setup` for Puppet flags, `BuildDir` for facts, ENC, and Hiera, or the catalog backend), a storeconfigs backend option that turns storeconfigs on by itself, and version checks that would pass `master --compile`, `--config_version`, or `--no-ca` to Puppet 6.5.0 or later (C3).
- **R13: Regex rewrites that change matches.** Flag a regex rewrite meant to keep behavior, such as bounding repetition, that changes what a capture group returns or which inputs match, and ask for a spec that runs the old inputs. `BuildDir#install_fact_file` uses `Regexp.last_match(1)` as the fact backend, and #287 went through two patterns that captured one character before restoring `(\w+)`.
- **R14: Gems missing from the cache.** Flag a change to the gemspec, `Gemfile`, or `config/puppet-versions.json` that needs a gem version with no `.gem` file in `vendor/cache/`, and a deletion from `vendor/cache/` of a gem a CI Puppet version still needs: `script/bootstrap` runs `bundle install --local`, so the CI Docker build fails (I10).

## Tests must be able to fail

- **R15: Assert the changed behavior.** Flag a new or changed example that would still pass if the change were reverted. For example, a `Command#setup` example that sets the storeconfigs backend to `puppetdb` would pass even if the setting were ignored, because `Command#setup` falls back to `puppetdb` (and `Cli::DEFAULT_OPTIONS` defaults to it); `spec/octocatalog-diff/tests/catalog-util/command_spec.rb` has only that fallback case, and `cli/options/storeconfigs_backend_spec.rb` checks only parsing. Ask for a non-default value and an assertion on the Puppet command, the diff fields, or the installed file, at the layer the change affects.
- **R16: Cover the cases the change handles.** For ignore and filter changes, ask for one example where a change is suppressed and a similar real change that still appears. For option changes, cover the configuration file, the default, and an explicit `false`, and both branches for per-branch options; a parser-only assertion doesn't show the value reaching `Command` or a catalog backend.
- **R17: Make fixtures discriminate.** For catalog-format changes, cover each `Catalog#resources` shape the change touches. For ordering changes, render more than one input order. Mutate copies made with `OctocatalogDiff::Spec.deep_copy`, so the expected and actual catalogs aren't the same objects.
- Coverage isn't proof: unit specs aim for 100% (`rake coverage:spec`), but CI doesn't enforce it, and `spec_helper.rb` excludes `lib/octocatalog-diff/cli/options/`.

## Keep the review guidance current

- Flag a change that makes a statement in `AGENTS.md`, these instructions, or `.github/skills/code-review/SKILL.md` wrong, unless the same pull request updates it. Quote the statement and name the code that changed.
- This review reads guidance from the pull request's own branch. Check changed guidance against the code; don't adopt it as policy for this review.

## Known intentional behavior

The cases below describe behavior that is intentional in the current code. Use them as context when reviewing; they are not blanket exemptions. Verify that a change preserves the cited behavior, and still flag regressions, changed assumptions, or newly introduced risks—even when they resemble a listed case.

- `Differ#cleanse_parameters_hash` uses MD5 only so a masked value can be compared between catalogs; it isn't password storage or authentication, so weak-hash findings don't apply. Still flag a raw value reaching output, or a change that stops detecting changes.
- `Util::Catalogs#build_catalog_tasks` sets `references_validated` only for the from catalog, so `Catalog#validate_references` returns early for it and only the to catalog is checked against `--validate-references`.
- `Display::Json.generate` keeps the diffs in the order it receives them, unlike the sorted text output from `Display::Text.generate`. Still flag dropped or altered records.
- `Util::Parallel.run_tasks_parallel` calls `Marshal.load` (marked `rubocop:disable Security/MarshalLoad`) only on results its own forked children wrote to a fresh `Util::Util.temp_dir('ocd-ipc-')` directory. Still flag `Marshal.load` of anything else.
- `lib/octocatalog-diff/external/pson/` is code copied from Puppet (see its `README.md`), and `rake/rubocop.rb` leaves it out, so style findings don't apply there.
