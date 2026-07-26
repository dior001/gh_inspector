# frozen_string_literal: true

# Note that the README is generated from the class comments, so it's a bit
# wider scope than your average class comment.

module GhInspector
  # To get started using The Issues Inspector, you will need to
  # create an inspector instance. This class is main public API for querying issues.
  #
  # #### Getting Started
  #
  # Create an instance of `GhInspector::Inspector`, you can then ask it to search
  # based on your raised exception, or as a direct query yourself.
  #
  # ``` ruby
  # require 'gh_inspector'
  # inspector = GhInspector::Inspector.new "orta", "eigen"
  # # Either use an error:
  # inspector.search_exception an_error, ArtsyUI.new
  # # Or use a specific query:
  # inspector.search_query "Someone set us up the bomb"
  # ```
  #
  # By default this would output:
  #
  # ```
  # Looking for related issues on CocoaPods/CocoaPods...
  #
  #   - undefined method `to_ary' for #<Pod::Specification name="iVersion">Did you mean? to_query
  #     https://github.com/CocoaPods/CocoaPods/issues/4748 [closed] [1 comment]
  #
  #   - NoMethodError - undefined method `to_ary' for Pod EAIntroView
  #     https://github.com/CocoaPods/CocoaPods/issues/4391 [closed] [15 comments]
  #
  #   - Do a search on GitHub for issues relating to a crash?
  #     https://github.com/CocoaPods/CocoaPods/issues/4391 [open] [3 comments]
  #
  # and 10 more at:
  # https://github.com/CocoaPods/CocoaPods/search?q=undefined+method+%60to_ary%27&type=Issues
  # ```
  #

  class Inspector
    # @return [String] the owner (user or organization) of the GitHub repo being searched.
    attr_accessor :repo_owner

    # @return [String] the name of the GitHub repo being searched.
    attr_accessor :repo_name

    # @return [String, nil] the last query that was searched for.
    attr_accessor :query

    # @return [Sidekick] the object that performs the actual GitHub API search.
    attr_accessor :sidekick

    # @return [Boolean] whether to print extra diagnostic output (e.g. the request URL).
    attr_accessor :verbose

    # Builds an inspector from a GitHub "owner/repo" style slug.
    #
    # @param slug [String] a repo identifier in "orta/eigen" form.
    # @return [Inspector] a new inspector for the given repo.
    def self.from_slug(slug)
      details = slug.split '/'
      Inspector.new details.first, details.last
    end

    # @param repo_owner [String] the owner (user or organization) of the GitHub repo, e.g. "orta".
    # @param repo_name [String] the name of the GitHub repo, e.g. "eigen".
    # @param verbose [Boolean] whether to print extra diagnostic output, such as the request URL.
    def initialize(repo_owner, repo_name, verbose: false)
      self.repo_owner = repo_owner
      self.repo_name = repo_name
      self.verbose = verbose
      self.sidekick = Sidekick.new(self, repo_owner, repo_name)
    end

    # Will do some magic to try and pull out a reasonable search query
    # for an exception, then searches with that
    #
    # @param exception [Exception] the raised exception to search for.
    # @param delegate [#inspector_started_query, nil] an optional UI delegate conforming to the
    #   {Evidence} protocol. Defaults to a new {Evidence} instance when omitted.
    # @return [InspectionReport, nil] the report of matching issues, or `nil` on a network failure.
    def search_exception(exception, delegate = nil)
      query = ExceptionHound.new(exception).query
      search_query(query, delegate)
    end

    # Queries for an specific search string
    #
    # @param query [String] the search terms to send to the GitHub issue search API.
    # @param delegate [#inspector_started_query, nil] an optional UI delegate conforming to the
    #   {Evidence} protocol. Defaults to a new {Evidence} instance when omitted.
    # @return [InspectionReport, nil] the report of matching issues, or `nil` on a network failure.
    def search_query(query, delegate = nil)
      delegate ||= Evidence.new
      sidekick.search(query, delegate)
    end
  end
end
