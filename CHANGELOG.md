### Master

### 1.1.4

* Modernize the gem for current Ruby: raise `required_ruby_version` to 3.1, add a `.ruby-version`
  pinned to 4.0.6, and fix compatibility with Ruby 4.0 - NecroRuby
* Declare `erb` and `json` as explicit runtime dependencies now that they're bundled (not default) gems - NecroRuby
* Move development dependencies out of the gemspec and into the Gemfile, and upgrade them all to
  current, maintained versions (RSpec 3.13, RuboCop 1.88, Rake 13, Pry 0.14, YARD 0.9) - NecroRuby
* Replace the unmaintained Travis CI config with a GitHub Actions workflow, tested against
  Ruby 3.1 through 4.0.6, that also runs `bundler-audit` - NecroRuby
* Add SimpleCov and bring test coverage to 100% - NecroRuby
* Add YARD documentation to every public class and method - NecroRuby

### 1.1.3

* Require IRB early in the lib's lifecycle - segiddins

### 1.1.2

* URL escape the query for GH issues - revolter

### 1.1.1

* Allow either all typoes, or all no typoes in the delegate call - revolter

### 1.1.0

* Fixes typos in the delegate methods - revolter
* Adds support for showing how to click on a link in terminal - 0xced

### 1.0.3

* Fixes for URLs with spaces - orta

### 1.0.0

* Initial major release - orta + krausefx 
