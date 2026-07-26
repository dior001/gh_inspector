# frozen_string_literal: true

lib = File.expand_path('lib', __dir__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
require 'gh_inspector/version'

Gem::Specification.new do |spec|
  spec.name          = 'gh_inspector'
  spec.version       = GhInspector::VERSION
  spec.authors       = ['Orta Therox', 'Felix Krause']
  spec.email         = ['orta.therox@gmail.com', 'gh_inspector@krausefx.com']

  spec.license       = 'MIT'
  spec.summary       = 'Search through GitHub issues for your project for existing issues about a Ruby Error.'
  spec.description   = spec.summary

  spec.homepage      = 'https://github.com/orta/gh_inspector'
  spec.required_ruby_version = '>= 3.1'

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = spec.homepage
  spec.metadata['changelog_uri'] = "#{spec.homepage}/blob/master/CHANGELOG.md"
  spec.metadata['rubygems_mfa_required'] = 'true'

  spec.files         = `git ls-files -z`.split("\x0").reject { |f| f.match(%r{^(test|spec|features)/}) }
  spec.require_paths = ['lib']

  # `erb` and `json` shipped as default gems bundled with the Ruby
  # interpreter for a long time, but are no longer guaranteed to be present
  # without being declared explicitly, so they're listed here rather than
  # relied upon implicitly.
  spec.add_dependency 'erb', '>= 4.0'
  spec.add_dependency 'json', '>= 2.6'
end
