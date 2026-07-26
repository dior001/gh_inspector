# gh_inspector Modernization Report

This branch modernizes `gh_inspector` for current Ruby (verified through Ruby 4.0.6) and current
tooling. The gem's runtime behavior is unchanged — every existing public method, including the
deprecated, misspelled delegate callbacks kept for backwards compatibility, still works exactly as
before. This was a maintenance/modernization pass, not a rewrite.

## Ruby compatibility

The gem's actual code already ran on Ruby 4.0.6 without errors or warnings (`ruby -w` was silent) —
this is a small, well-behaved library with no reliance on removed stdlib or deprecated APIs. What it
was missing was an explicit, honest declaration of that support:

* Added `.ruby-version` pinned to `4.0.6`.
* Raised `required_ruby_version` in the gemspec from unset (effectively "any") to `>= 3.1`, a floor
  the gem can genuinely support and that we can test in CI.
* Added `.github/workflows/ci.yml` testing Ruby 3.1, 3.2, 3.3, 3.4, and 4.0.6 (see "CI" below).
* Declared `erb` and `json` as explicit runtime dependencies (`gh_inspector.gemspec`). Both used to
  ship as default gems bundled with the interpreter; recent Ruby releases have been moving these to
  "bundled gem" status, meaning they're no longer guaranteed to be resolvable/loadable without being
  declared. Requiring them implicitly was a latent risk for anyone on a minimal Ruby install.
* Added `# frozen_string_literal: true` to every lib file. This was previously undeclared; auditing
  every string mutation site (`gsub`, `<<`, interpolation) confirmed nothing relies on mutable string
  literals, so this was a safe, free performance/safety win.
* Replaced `Time.send :include, PrettyDate` with a plain `class Time; include PrettyDate; end`
  reopen. `Module#include` has been a public method since Ruby 2.1, so the `send` was unnecessary
  indirection; the reopen form is also what modern RuboCop/YARD expect.
* Simplified the `if/else` inside `Sidekick#search` (previously wrapped in a
  `rubocop:disable Style/IfInsideElse`/`enable` pair) into a plain `if/elsif/else`, removing the need
  for the disable comment entirely.

No behavior changed as part of these fixes — they're purely about making already-working code
explicit and provable in CI.

## Dependency changes

All development dependencies were upgraded to current, actively maintained major versions, and moved
out of the gemspec into the `Gemfile`'s `:development, :test` group (the gemspec now only lists the
gem's actual runtime dependencies — this is also what modern RuboCop's
`Gemspec/DevelopmentDependencies` cop expects).

| Gem | Before | After |
|---|---|---|
| `bundler` (gemspec dev dep) | `~> 1.11` | removed — was pinning a Bundler major that predates the one shipped with modern Ruby; the project doesn't need to pin its own Bundler |
| `pry` | `~> 0.6` | `~> 0.14` |
| `rake` | `~> 10.0` | `~> 13.0` |
| `rspec` | `~> 3.0` | `~> 3.13` |
| `rubocop` | `~> 0` (any 0.x) | `~> 1.88` |
| `yard` | `~> 0` (any 0.x) | `~> 0.9` |
| `rubocop-performance` | *(new)* | `~> 1.26` — extra Performance cops used in the new lint config |
| `simplecov` | *(new)* | `~> 0.22` — coverage measurement, see below |
| `webmock` | *(new)* | `~> 3.24` — stubs the one real HTTP call the gem makes, so it can be exercised in tests without hitting the network |
| `bundler-audit` | *(new)* | `~> 0.9` — dependency CVE scanning, see below |
| `erb` (runtime) | implicit stdlib | `>= 4.0`, explicit runtime dependency |
| `json` (runtime) | implicit stdlib | `>= 2.6`, explicit runtime dependency |

Nothing here is a dead/abandoned dependency — the gem had zero real runtime dependencies, and all the
dev tooling had a straightforward, actively maintained upgrade path. `bundle install` resolves cleanly
(45 gems) with these versions on Ruby 4.0.6.

## Security

Ran `bundler-audit check --update` against the full resolved dependency set (including all
transitive dependencies of the new dev gems, e.g. `webmock`'s `addressable`/`public_suffix`/`crack`):

```
No vulnerabilities found
```

No CVEs were found in the gem's own runtime dependencies (there were essentially none to begin with)
or in the updated dev toolchain. Other than the audit itself, the main security-relevant change is
adding `rubygems_mfa_required: 'true'` gemspec metadata, which requires the gem owner to have MFA
enabled to push new versions to RubyGems — a supply-chain hardening step RubyGems recommends for all
published gems.

The gem's one network call (`Sidekick#get_api_results`) was already using `https://` with
`use_ssl = true` against `api.github.com`, so no transport-security changes were needed there.

## Test coverage

* **Before:** 88.0% line coverage (154/175 lines), measured by adding SimpleCov to the *original,
  unmodified* code and running the existing 26-example suite.
* **After:** **100.0%** line coverage (194/194 lines), 42 examples, 0 failures.

Coverage gaps closed:

* **`Sidekick#get_api_results`** (the real `Net::HTTP` call) was never exercised — every existing
  spec stubbed it out. Added a `webmock`-backed spec (`spec/inspector/sidekick_spec.rb`, "making a
  real HTTP request") that stubs the actual GitHub search URL and drives the real request/response/
  JSON-parsing path, plus a case for the `verbose` `puts "URL: ..."` branch.
  `WebMock.disable_net_connect!` is enabled globally in `spec_helper.rb` so no spec can accidentally
  hit the real network.
* **Deprecated `Evidence` delegate callbacks** (`inspector_successfully_recieved_report`,
  `inspector_recieved_empty_report`) — the *bodies* of these methods (the `warn` + forwarding call)
  were never directly invoked; only the deprecated method *names* were exercised indirectly via
  `Sidekick`. Added direct specs in `evidence_spec.rb` asserting both the deprecation warning
  (`to_stderr`) and that they forward to the modern method.
  the deprecated method to the current one, and inspecting the resulting warning.
* **`PrettyDate#to_pretty`**: only the "weeks ago" and absolute-date branches were covered by the
  fixture data's timestamps. Added `spec/inspector/pretty_date_spec.rb`, a focused spec covering every
  branch of the relative-time `case` (just now / a second / N seconds / a minute / N minutes / an
  hour / N hours / a day / N days / a week / N weeks / absolute date fallback) by stubbing `Time.now`.

## Documentation

* Added YARD `@param`/`@return` docs to every public method and `attr_accessor` across `Inspector`,
  `Sidekick`, `Evidence`, `ExceptionHound`, `InspectionReport`, `Issue`, and `PrettyDate` — previously
  only prose-level class comments existed, with no per-attribute or per-parameter documentation.
  `yard stats` reports **100.00% documented** (18 methods, 18 attributes, 7 classes, 2 modules, 2
  constants).
* Verified `rake readme` (which regenerates the README's "Usage" section from the YARD docstrings on
  `Inspector`/`Evidence`) still produces byte-identical output after all the doc and refactoring
  changes — the generator task itself needed two Ruby-4-compatibility fixes (see below) but its
  output contract is unchanged.
* Refreshed the README: noted the Ruby 3.1+ (tested through 4.0) requirement, mentioned that
  `rake spec` also runs RuboCop, added a note about running `bundler-audit` before release, and
  corrected the "zero dependencies" claim in the Vision section to reflect the new explicit `erb`/
  `json` runtime dependencies.

## Lint

Rewrote `.rubocop.yml` for RuboCop 1.88 (`NewCops: enable`, `TargetRubyVersion: 3.1`) — the old config
referenced cop names that no longer exist (`Layout/AlignHash` → `Layout/HashAlignment`,
`Lint/HandleExceptions` → `Lint/SuppressedException`, `Metrics/LineLength` → `Layout/LineLength`,
etc.) and would no longer even load. Preserved the project's existing style preferences (long lines
allowed up to 370 chars, high method/class complexity ceilings, disabled `Style/Documentation` since
this project documents at the class-prose level plus now full YARD tags, etc.) rather than forcing an
unrelated style rewrite.

Added the `rubocop-performance` extension for a handful of real, low-risk perf wins (`match?` instead
of `=~`/`String#include?` instead of literal regex, etc.).

Fixed everything the new config flagged: heredoc style, redundant `rubocop:disable` comments for cops
that no longer exist, an empty `describe` block, a `frozen_string_literal`-related `FrozenError` that
surfaced once literals stopped being auto-mutable (`message = ""` → `message = +""` in a couple of
specs, same fix in the Rakefile's `readme` task), a private method's boolean positional parameter
converted to a keyword argument (`print_open_link_hint(newline: true)`), a single-character method
parameter renamed to `attrs`, and extracting the `PrettyDate` module + `Time` monkeypatch out of
`evidence.rb` into their own `lib/gh_inspector/pretty_date.rb` (this earns a `require`, not a full
rewrite — `Evidence` and `PrettyDate`/`Time` are conceptually separate, `PrettyDate` didn't need to
live inside `evidence.rb` at all).

`bundle exec rake spec` (specs + RuboCop, the project's existing default Rake task) passes cleanly:
**42 examples, 0 failures, 100% coverage, 0 RuboCop offenses.**

Considered adding `rubocop-rspec` as well, but its default cops (`RSpec/MessageSpies`,
`RSpec/DescribedClass`, `RSpec/SpecFilePathFormat`, `RSpec/MultipleDescribes`, ...) would require
rewriting most of the existing, working spec suite's conventions for no functional benefit, which
felt like scope creep for a modernization pass — left out rather than papering over with blanket
disables.

## CI

Replaced `.travis.yml` (Travis CI's free OSS tier has been defunct for years; the config also only
tested Ruby 2.1–2.5) with `.github/workflows/ci.yml`, a GitHub Actions workflow that runs
`bundle exec rake spec` and `bundle exec bundler-audit check --update` across Ruby 3.1, 3.2, 3.3, 3.4,
and **4.0.6**.

## Notable design decisions

* Kept every deprecated/misspelled delegate method (`inspector_successfully_recieved_report`,
  `inspector_recieved_empty_report`) fully intact and documented as deprecated — these exist purely
  for consumer backwards compatibility and removing or renaming them would be a breaking change
  unrelated to modernization.
* Did not change `Evidence#inspector_could_not_create_report`'s use of `error.name`. This is a
  pre-existing rough edge (real `Exception` instances don't respond to `#name`; only `Class` does) —
  it's never hit in practice because every existing test passes a stub object with `.name` defined
  rather than a real raised exception through the default `Evidence` delegate. Fixing it would change
  the delegate's documented contract (`@param error [Exception, #name]`) and is orthogonal to Ruby
  4.0.6 compatibility or dependency modernization, so it's flagged here for the maintainer rather than
  silently changed.
* Bumped the gem version to `1.1.4` (from `1.1.3`) to reflect this as a real, releasable change set.
* `Gemfile.lock` is intentionally not committed, matching the pre-existing `.gitignore` and the
  standard convention for gem projects (consumers resolve against the gemspec; the lockfile is a
  local development convenience). `bundle install` was verified to resolve cleanly from scratch on
  Ruby 4.0.6 throughout this work.
