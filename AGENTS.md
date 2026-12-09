# Repository knowledge

`octocatalog-diff` is a Ruby gem and CLI that obtains two Puppet catalogs and
reports changes in deployed state. Developers, CI jobs, and Ruby API callers
consume its text, JSON, exit status, and versioned API objects.

## Layout

- `bin/octocatalog-diff`: load configuration and invoke `Cli.cli`.
- `lib/octocatalog-diff/cli.rb` and `lib/octocatalog-diff/cli/`: option merging, node dispatch,
  comparison orchestration, and printing.
- `lib/octocatalog-diff/api/v1/`: public catalog, diff, config, and override API.
- `lib/octocatalog-diff/catalog.rb` and `lib/octocatalog-diff/catalog/`: common catalog access and
  computed, JSON, PuppetDB, PuppetMaster, and noop backends.
- `lib/octocatalog-diff/catalog-util/`: bootstrap checkouts, prepare isolated
  compilation directories, facts, ENC, Hiera, and Puppet commands.
- `lib/octocatalog-diff/catalog-diff/`: normalization in `Differ`, optional
  filters, and text/JSON renderers.
- `lib/octocatalog-diff/util/`: catalog task routing, fork-based parallelism,
  script execution, and shared utilities.
- `spec/octocatalog-diff/tests/`: unit specs and `spec_helper.rb` helpers.
- `spec/octocatalog-diff/integration/`: end-to-end specs.
- `spec/octocatalog-diff/fixtures/`, `spec/octocatalog-diff/mocks/`, and
  `spec/octocatalog-diff/support/`: test data and service substitutes.
- `script/`: development/CI commands; `scripts/`: shipped runtime scripts.
- `config/puppet-versions.json`, `octocatalog-diff.gemspec`, and `vendor/cache/`:
  Puppet dependency selection and cached gems.

## Commands

- Bootstrap dependencies with `script/bootstrap` in a development checkout.
- Run all specs with `rake` (the default task is `spec:all`).
- Run unit specs with `bundle exec rspec spec/octocatalog-diff/tests`.
- Run an integration file with `bundle exec rspec` followed by its path under
  `spec/octocatalog-diff/integration/`.
- Run configured style checks with `bundle exec rake rubocop`; `script/fmt`
  invokes RuboCop using `.rubocop.yml`.
- Rebuild the generated options reference with `rake doc:build`.
- Follow `.github/workflows/main.yml` for CI: Docker builds on Ruby 2.6,
  Puppet 4.10.10, 5.5.22, 6.18.0, and 7.3.0, then `script/cibuild`.
  That script requires `PUPPET_VERSIONS`. These jobs enable RSpec but set
  `RUBOCOP_TEST=false`; do not assume CI currently enforces lint or coverage.
- Treat the gemspec's Ruby minimum (2.6.0) and the actual CI matrix as current
  evidence; the older compatibility claims in `.github/CONTRIBUTING.md` differ.

## Invariants

- **I1: Option presence matters.** `Cli.cli` fills missing keys from config,
  then defaults, using `key?`; explicit `false` must survive. Its veto handling
  removes configured values for `--no-hiera-config` and other negative flags.
- **I2: Branch routing is directional.** `Util::Catalogs#build_catalog_tasks`
  translates matching `from_`/`to_` options into unprefixed backend arguments,
  removes prefixed keys, and marks only the from-catalog references validated.
  String options using `Options.option_globally_or_per_branch_string` retain
  a branch-specific value even if the global flag appears later.
- **I3: Compare deployed state, not catalog noise.** `Differ#filter_and_cleanup`
  skips only boolean-true exported resources, identifies a `File` by its
  `parameters.path` when present, and sorts tags. `cleanse_parameters_hash`
  removes `before`/`require` and sorts only `notify`, `subscribe`, and `tag`
  arrays; other parameter arrays are not generally sets. Optional filters keep
  order too: `EquivalentArrayNoDatatypes#filtered?` requires equal size and
  compares converted elements position by position, and
  `SingleItemArray#filtered?` matches only one element against a scalar.
- **I4: To-catalog ignore tags are authoritative.** `Differ#ignore_tags` uses
  tags from the to-catalog for surviving resources. From-catalog tags apply
  only to deleted resources, identified by both type and title.
- **I5: Sensitive values remain comparable but masked.**
  `Differ#cleanse_parameters_hash` replaces marked parameters with a digest
  marker before diffing, preserving change detection without printing raw values.
- **I6: Compile against isolated configuration.** `BuildDir` prepares a temp
  directory with environment links, facts, ENC output, Hiera, and routes.
  `BuildDir#install_routes_yaml` sets the catalog cache to `json`, avoiding
  sending compiled catalogs to PuppetDB even with storeconfigs enabled.
  `BuildDir#environment` and `Command#setup` must refer to the same environment.
- **I7: Parallel results retain identity and failure.** `Util::Parallel.run_tasks`
  returns results in task order, not completion order, in both execution modes.
  Status is true for success, false for failure, nil for cancellation.
  `Util::Catalogs#build_catalog_parallelizer` prefers an actual exception over
  `IncompleteTask` and associates ordered results with their from/to tasks.
- **I8: Path filtering cannot erase real changes.**
  `Filter::CompilationDir#filtered?` strips the old compilation directory from
  the old value and the new directory from the new value, including nested
  containers; it suppresses a value change only if normalized values are equal.
  Resource additions/removals with compilation-directory titles are a separate case.
- **I9: Text output has a stable total order.** `Display::Text.generate` sorts
  resource names; its detail helpers sort hash keys. Equivalent input ordering
  must not change rendered text. This does not promise sorted JSON diff arrays.

## Contracts

- **C1: CLI status.** `Cli.cli` returns 0 for no differences, 2 for successful
  comparison with differences, and defines 1 for failure; `bin/octocatalog-diff`
  exits with the result. A difference on any node contributes status 2.
  Catalog failures must not become an empty successful comparison.
- **C2: Public diff values.** `API::V1::Diff` exposes named fields through
  `to_h`, used by `Display::Json` with string keys. Additions carry only a new
  value/location, removals only an old value/location, and changes both.
  `!` denotes a nested change, not a whole-resource addition/removal.
  Preserve named API and JSON semantics; the raw indexed representation is
  explicitly not a stable public interface.
- **C3: Puppet invocation.** `Command#setup` uses `master --compile` before
  Puppet 6, rejects 6.0 through versions below 6.5, and uses `catalog compile`
  from 6.5. It gates removed flags by version. A selected storeconfigs backend
  affects compilation only when storeconfigs is enabled; absent selection
  falls back to `puppetdb`.

## History-sensitive areas

- Review dependency/cache changes together: history records cache cleanup
  `e26494d`, its revert `f499b48`, and another cleanup `9a6d343`.
  The available history does not establish the failure mechanism.
- Exercise fact-file selection when changing `BuildDir#install_fact_file`:
  history records corrections `81c8950` and `8a5c486` in this file after regex
  changes. Do not infer the original defect from commit subjects alone.

## Conventions

- Use `Catalog#resources` rather than hard-coding one JSON envelope; it accepts
  top-level resources, `data.resources`, and `catalog.resources`.
- Use `OctocatalogDiff::Spec.build_catalog`, `deep_copy`, and `diff_match?`
  for small behavioral tests; assert the actual diff fields, not just execution.
- Keep runtime scripts in `scripts/`: the gemspec packages that directory and
  `Util::ScriptRunner` resolves built-in scripts there.

## Keep this file true

- Update this file in the same pull request when its named commands, paths,
  invariants, or contracts change.
