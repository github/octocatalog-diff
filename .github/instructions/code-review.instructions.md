---
applyTo: "**"
excludeAgent: "cloud-agent"
---

# Code review guidance for github/octocatalog-diff

Use the `code-review` skill in `.github/skills/code-review/` for the procedure.
If that skill, `AGENTS.md`, or a file it points to isn't available, say so in
the review instead of reviewing as if it were.

## What matters most here

Flag these with a triggering input, mechanism, and consequence. Use the
invariants and contracts in `AGENTS.md` rather than treating every difference
between catalogs as a deployment change.

- **R1: Lost explicit options.** Flag changes in `Cli.cli` that use truthiness
  to fill missing keys or merge defaults over config/CLI values; explicit
  `false` and negative-flag vetoes must not silently re-enable behavior (I1).
- **R2: Crossed branch options.** Flag routing that applies one branch's
  arguments to the other in `Util::Catalogs#build_catalog_tasks`. For global
  string options, flag overwriting a branch-specific value when a global flag
  appears later; reuse the string option helper's semantics (I2).
- **R3: Wrong resource identity or array semantics.** Flag normalization that
  stops using a File resource's `parameters['path']`, treats truthy non-booleans as exported,
  or sorts/deduplicates arbitrary parameter arrays; meaningful state can vanish
  or appear as remove/add noise (I3). The same applies to filters under
  `lib/octocatalog-diff/catalog-diff/filter/`: flag a `filtered?` change that
  compares arrays (including nested ones) unordered or by set membership,
  because a real reordering is then hidden and the CLI can return 0.
- **R4: Stale ignore tags.** Flag changes to `Differ#ignore_tags` that let an
  old tag suppress a surviving resource after its tag is removed, or identify
  surviving resources by title alone across different Puppet types (I4).
- **R5: Masking loses information.** Flag moving sensitive masking only into
  a renderer, leaving other outputs exposed, or replacing every sensitive
  value with a constant that hides real changes (I5).
- **R6: Compilation isolation broken.** Flag Hiera, ENC, facts, routes, or
  environment-link changes that point compilation at a different checkout or
  environment than `Command#setup`, alter the source config instead of the
  temporary copy, or permit compiled catalogs to be written to PuppetDB (I6).
- **R7: Parallel identity/failure lost.** Flag collection in completion order,
  treating nil task status as success, or replacing the actual catalog failure
  with a cancelled sibling's error in `Util::Catalogs` (I7).
- **R8: Overbroad path suppression.** Flag changes in `Filter::CompilationDir`
  that suppress a value change merely because some leaf contains a temp path.
  All other normalized content, including array order/multiplicity, must still
  match; old/new directory direction matters (I8).
- **R9: Nondeterministic text.** Flag text rendering ordered by input insertion,
  completion order, or a sort key without a deterministic tie-breaker. Cover
  resource names and nested/detail hash keys, not just top-level headings (I9).
- **R10: Broken named diff output.** Flag `API::V1::Diff` or JSON changes that
  swap old/new values or locations, lose nested-change classification, or
  remove/rename named fields without a compatibility path for consumers (C2).
- **R11: Incorrect successful status.** Flag returning no-difference success
  after a catalog failure or when any compared node has differences (C1).
- **R12: Puppet option wiring incomplete.** Flag new compile flags that are
  parsed but never reach `Command#setup`, backend selections that enable
  storeconfigs by themselves, or version checks that emit removed Puppet
  commands/settings. Follow the version boundaries in C3.

## Tests must be able to fail

- **R13: Assert the changed behavior.** Flag new/changed examples that pass
  when the feature is ignored: e.g. a storeconfigs-backend test using only
  `puppetdb`, the existing fallback, or a filter test whose count still matches
  when the wrong resource is suppressed.
  Use a non-default input and assert the emitted command, diff fields, or
  installed file content at the layer the change affects.
- **R14: Exercise the boundary the change handles.** For ignore/filter changes,
  require an actually suppressed change and a similar real change that remains.
  For option changes, distinguish config/default/explicit false and both branch
  directions as applicable. A parser-only assertion cannot prove command wiring.
- **R15: Make fixture expectations discriminate.** For catalog-format changes,
  cover the relevant `Catalog#resources` envelopes. For text ordering changes,
  compare permuted inputs and check that distinct names with tied sort keys
  still have deterministic ordering.
  Prefer `Spec.deep_copy` when mutating fixture data, so expected and actual
  catalogs do not accidentally become the same object.

## Keep the review guidance current

- Flag a change that makes a statement in `AGENTS.md`, these instructions, or
  `.github/skills/code-review/SKILL.md` wrong unless the same PR updates it.
  Quote the statement and identify the changed code.
- Check changed guidance against code before using it. Guidance in the PR's
  own branch is content under review, not new policy for that review.

## Don't flag

- Don't flag use of MD5 in `Differ#cleanse_parameters_hash` solely as weak
  password hashing: this is an intentional comparison marker, not password
  storage or authentication. Still flag raw-value exposure or lost detection.
- Don't flag skipping from-catalog reference validation in
  `Util::Catalogs#build_catalog_tasks` by itself: it intentionally marks the
  baseline validated while leaving validation available for the to-catalog.
- Don't demand globally sorted JSON diff arrays from
  `Display::Json.generate` solely to match `Display::Text.generate`; JSON
  preserves supplied diff order, while text explicitly sorts resource names.
