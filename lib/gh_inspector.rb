# frozen_string_literal: true

require 'gh_inspector/version'
require 'gh_inspector/inspector'
require 'gh_inspector/sidekick'
require 'gh_inspector/evidence'
require 'gh_inspector/exception_hound'

# GhInspector searches a GitHub repository's issues for existing reports
# that match a raised exception or an arbitrary search query, so that users
# hitting a known problem can find a fix or workaround instead of filing a
# duplicate issue.
#
# See {GhInspector::Inspector} for the primary entry point.
module GhInspector
end
