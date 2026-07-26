# frozen_string_literal: true

require 'gh_inspector/version'
require 'gh_inspector/pretty_date'
require 'time'

module GhInspector
  # How many issues are printed inline by {Evidence#inspector_successfully_received_report}
  # before falling back to just linking to the full search results.
  NUMBER_OF_ISSUES_INLINE = 3

  # The default user interface for the inspector, its public API should be
  # considered the protocol for other classes wanting to provide a user interface.
  #
  # Your custom objects will be verified at runtime that they conform to the protocol.
  #
  # You can see the default implementation at
  # [lib/evidence.rb](/orta/gh-issues-inspector/tree/master/lib/evidence.rb).
  #
  # Both `search_query` and `search_exception` take your custom delegate as a 2nd optional parameter.
  #
  # ``` ruby
  # require 'gh_inspector'
  # inspector = GhInspector::Inspector.new "orta", "eigen"
  # inspector.search_exception an_error, ArtsyUI.new
  # ```
  #
  # or
  #
  # ``` ruby
  # require 'gh_inspector'
  # inspector = GhInspector::Inspector.new "fastlane", "fastlane"
  # inspector.search_query "Someone set us up the bomb", FastlaneUI.new
  # ```
  #

  class Evidence
    # Called just as the investigation has begun.
    #
    # @param query [String] the search query about to be sent to GitHub.
    # @param inspector [Inspector] the inspector performing the search.
    # @return [void]
    def inspector_started_query(query, inspector)
      puts "Looking for related GitHub issues on #{inspector.repo_owner}/#{inspector.repo_name}..."
      puts "Search query: #{query}" if inspector.verbose
      puts ""
    end

    # Deprecated: Please use `inspector_successfully_received_report` instead.
    #
    # @param report [InspectionReport] the report of matching issues.
    # @param inspector [Inspector] the inspector that performed the search.
    # @return [void]
    def inspector_successfully_recieved_report(report, inspector)
      warn "[DEPRECATION] `inspector_successfully_recieved_report` is deprecated. Please use `inspector_successfully_received_report` instead."
      inspector_successfully_received_report(report, inspector)
    end

    # Called once the inspector has received a report with more than one issue.
    #
    # @param report [InspectionReport] the report of matching issues.
    # @param inspector [Inspector] the inspector that performed the search.
    # @return [void]
    def inspector_successfully_received_report(report, inspector)
      report.issues[0..(NUMBER_OF_ISSUES_INLINE - 1)].each { |issue| print_issue_full(issue) }

      if report.issues.count > NUMBER_OF_ISSUES_INLINE
        puts "and #{report.total_results - NUMBER_OF_ISSUES_INLINE} more at: #{report.url}"
        puts ""
      end

      print_open_link_hint
    end

    # Deprecated: Please use `inspector_received_empty_report` instead.
    #
    # @param report [InspectionReport] the (empty) report.
    # @param inspector [Inspector] the inspector that performed the search.
    # @return [void]
    def inspector_recieved_empty_report(report, inspector)
      warn "[DEPRECATION] `inspector_recieved_empty_report` is deprecated. Please use `inspector_received_empty_report` instead."
      inspector_received_empty_report(report, inspector)
    end

    # Called once the report has been received, but when there are no issues found.
    #
    # @param report [InspectionReport] the (empty) report.
    # @param inspector [Inspector] the inspector that performed the search.
    # @return [void]
    def inspector_received_empty_report(report, inspector)
      puts "Found no similar issues. To create a new issue, please visit:"
      puts "https://github.com/#{inspector.repo_owner}/#{inspector.repo_name}/issues/new"
      print_open_link_hint(newline: true)
    end

    # Called when there have been networking issues in creating the report.
    #
    # @param error [Exception, #name] the error raised while contacting the GitHub API.
    # @param query [String] the search query that was being sent to GitHub.
    # @param inspector [Inspector] the inspector that performed the search.
    # @return [void]
    def inspector_could_not_create_report(error, query, inspector)
      puts "Could not access the GitHub API, you may have better luck via the website."
      puts "https://github.com/#{inspector.repo_owner}/#{inspector.repo_name}/search?q=#{query}&type=Issues&utf8=✓"
      puts "Error: #{error.name}"
      print_open_link_hint(newline: true)
    end

    private

    # Prints a single issue's title, link, state, comment count and relative update time.
    def print_issue_full(issue)
      puts " - #{issue.title}"
      puts "   #{issue.html_url} [#{issue.state}] [#{issue.comments} comment#{'s' unless issue.comments == 1}]"
      puts "   #{Time.parse(issue.updated_at).to_pretty}"
      puts ""
    end

    # Prints the macOS-specific hint about ⌘+double-click opening links, when relevant.
    def print_open_link_hint(newline: false)
      puts "" if newline
      puts "You can ⌘ + double-click on links to open them directly in your browser. 🔗" if RUBY_PLATFORM.include?('darwin')
    end
  end
end
