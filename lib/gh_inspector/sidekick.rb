# frozen_string_literal: true

require 'erb'
require 'json'
require 'net/http'
require 'uri'

module GhInspector
  # The Sidekick is the one who does all the real work.
  # They take the query, get the GitHub API results, etc
  # then pass them back to the inspector who gets the public API credit.
  class Sidekick
    # @return [String] the owner (user or organization) of the GitHub repo being searched.
    attr_accessor :repo_owner

    # @return [String] the name of the GitHub repo being searched.
    attr_accessor :repo_name

    # @return [Inspector] the inspector this sidekick is working on behalf of.
    attr_accessor :inspector

    # @return [Boolean] whether the delegate passed to {#search} implements the pre-2016
    #   misspelled `recieved`-style callback names instead of the current `received` ones.
    attr_accessor :using_deprecated_method

    # @param inspector [Inspector] the inspector this sidekick works on behalf of.
    # @param repo_owner [String] the owner (user or organization) of the GitHub repo, e.g. "orta".
    # @param repo_name [String] the name of the GitHub repo, e.g. "eigen".
    def initialize(inspector, repo_owner, repo_name)
      self.inspector = inspector
      self.repo_owner = repo_owner
      self.repo_name = repo_name
      self.using_deprecated_method = false
    end

    # Searches for a query, with a UI delegate
    #
    # @param query [String] the search terms to send to the GitHub issue search API.
    # @param delegate [Evidence] a UI delegate conforming to the {Evidence} protocol.
    # @return [InspectionReport, nil] the report of matching issues, or `nil` if the GitHub
    #   API request failed.
    def search(query, delegate)
      validate_delegate(delegate)

      delegate.inspector_started_query(query, inspector)
      url = url_for_request query

      begin
        results = get_api_results(url)
      rescue Timeout::Error, Errno::EINVAL, Errno::ECONNRESET, EOFError, Net::HTTPBadResponse, Net::HTTPHeaderSyntaxError, Net::ProtocolError => e
        delegate.inspector_could_not_create_report(e, query, inspector)
        return
      end

      report = parse_results query, results

      if report.issues.any?
        if using_deprecated_method
          delegate.inspector_successfully_recieved_report(report, inspector)
        else
          delegate.inspector_successfully_received_report(report, inspector)
        end
      elsif using_deprecated_method
        delegate.inspector_recieved_empty_report(report, inspector)
      else
        delegate.inspector_received_empty_report(report, inspector)
      end

      report
    end

    # @return [Boolean] whether the parent {#inspector} has verbose logging enabled.
    def verbose
      inspector.verbose
    end

    private

    # Generates a URL for the request
    #
    # @param query [String] the search terms to send to the GitHub issue search API.
    # @param sort_by [String, nil] an optional GitHub search API `sort` value (e.g. "created").
    # @param order [String, nil] an optional GitHub search API `order` value ("asc" or "desc").
    # @return [String] the fully-qualified GitHub search API URL.
    def url_for_request(query, sort_by: nil, order: nil)
      url = "https://api.github.com/search/issues?q="
      url += ERB::Util.url_encode(query)
      url += "+repo:#{repo_owner}/#{repo_name}"
      url += "&sort=#{sort_by}" if sort_by
      url += "&order=#{order}" if order

      url
    end

    # Gets the search results
    #
    # @param url [String] the GitHub search API URL to request.
    # @return [Hash] the parsed JSON response body.
    def get_api_results(url)
      uri = URI.parse(url)
      puts "URL: #{url}" if verbose
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true

      request = Net::HTTP::Get.new(uri.request_uri)
      response = http.request(request)

      JSON.parse(response.body)
    end

    # Converts a GitHub search JSON into a InspectionReport
    #
    # @param query [String] the search terms that were sent to the GitHub issue search API.
    # @param results [Hash] the parsed JSON response from the GitHub search API.
    # @return [InspectionReport] the resulting report.
    def parse_results(query, results)
      report = InspectionReport.new
      report.url = "https://github.com/#{repo_owner}/#{repo_name}/search?q=#{ERB::Util.url_encode(query)}&type=Issues&utf8=✓"
      report.query = query
      report.total_results = results['total_count']
      report.issues = results['items'].map { |item| Issue.new(item) }
      report
    end

    # Raises if `delegate` does not implement every method in the {Evidence} protocol
    # (allowing for the deprecated, misspelled method names as an alternative).
    #
    # @param delegate [Evidence] the UI delegate to check.
    # @return [void]
    def validate_delegate(delegate)
      deprecated_delegate_methods = %i[
        inspector_successfully_recieved_report
        inspector_recieved_empty_report
      ]
      new_delegate_methods = %i[
        inspector_successfully_received_report
        inspector_received_empty_report
      ]

      deprecated_delegate_methods.each do |deprecated_delegate_method|
        self.using_deprecated_method = true if delegate.methods.include?(deprecated_delegate_method)
      end

      e = Evidence.new
      protocol = e.public_methods false
      protocol.each do |m|
        is_deprecated_method = deprecated_delegate_methods.include?(m)
        is_new_delegate_method = new_delegate_methods.include?(m)

        raise "#{delegate} does not handle #{m}" unless delegate.methods.include?(m) || is_deprecated_method || is_new_delegate_method
      end
    end
  end

  # The result of a single {Sidekick#search}: the matching issues along with the metadata
  # needed to link back to the full GitHub search results.
  class InspectionReport
    # @return [Array<Issue>] the issues returned by the GitHub search API.
    attr_accessor :issues

    # @return [String] the URL to the full GitHub search results (beyond what's inline).
    attr_accessor :url

    # @return [String] the search terms that were sent to the GitHub issue search API.
    attr_accessor :query

    # @return [Integer] the total number of matching issues, which may be greater than
    #   `issues.count` when GitHub paginates the results.
    attr_accessor :total_results
  end

  # A single GitHub issue (or pull request) returned by the search API.
  class Issue
    # @return [String] the issue's title.
    attr_accessor :title

    # @return [Integer] the issue number.
    attr_accessor :number

    # @return [String] the URL to view the issue on GitHub.
    attr_accessor :html_url

    # @return [String] the issue's state, e.g. "open" or "closed".
    attr_accessor :state

    # @return [String] the issue's body/description text.
    attr_accessor :body

    # @return [Integer] the number of comments on the issue.
    attr_accessor :comments

    # @return [String] an ISO 8601 timestamp of when the issue was last updated.
    attr_accessor :updated_at

    # Builds an issue from a Hash of GitHub API attributes, assigning only the keys that
    # correspond to a known accessor.
    #
    # @param attrs [Hash, nil] the GitHub API's JSON representation of an issue, already
    #   parsed into a Hash of String keys to values.
    def initialize(*attrs)
      if attrs.length == 1 && attrs.first.is_a?(Hash)
        attrs.first.each { |k, v| send("#{k}=", v) if public_methods.include?(:"#{k}=") }
      end
    end
  end
end
