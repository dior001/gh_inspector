# frozen_string_literal: true

module GhInspector
  # Turns a raised exception into a search-friendly query string.
  #
  # Ruby exception messages are usually too specific to be useful as a
  # GitHub search query verbatim: they embed object memory addresses,
  # verbose stdlib phrasing, etc. The `ExceptionHound` cleans up an
  # exception's message so it has a better chance of matching an existing
  # issue about the same underlying problem.
  class ExceptionHound
    # @return [String] the (progressively cleaned up) exception message.
    attr_accessor :message

    # @param error [Exception, #to_s] the error to build a query from.
    def initialize(error)
      self.message = find_message(error)
    end

    # @param error [Exception, #to_s] the error to extract a message from.
    # @return [String] the raw message for the given error.
    def find_message(error)
      error.to_s
    end

    # Runs the message through each of the cleanup steps and returns the
    # resulting search query.
    #
    # @return [String] a search-friendly version of the exception's message.
    def query
      undefined
      simple_nil
      demangle_instances

      message
    end

    private

    # Simplifies the wordy "undefined local variable or method" phrasing
    # `NameError` uses down to just "undefined".
    def undefined
      self.message = message.gsub('undefined local variable or method', 'undefined')
    end

    # Simplifies `NoMethodError`'s "nil:NilClass" suffix down to just "nil".
    def simple_nil
      self.message = message.gsub('nil:NilClass', 'nil')
    end

    # Strips the memory address out of an inspected object
    # (e.g. `#<Foo:0x007f806a3248e8>` becomes `Foo`), since the address is
    # never going to match between two different processes.
    def demangle_instances
      self.message = regex_replace(message, /(#<.*>)/, /#<(.*):/)
    end

    # Replaces the first match of `find` in `string` with the first capture
    # group of `replace`, or returns `string` unmodified if `find` does not
    # match.
    def regex_replace(string, find, replace)
      if string.match(find)
        full = string.match(find)[0]
        simple = string.match(replace)[1]
        string.gsub(full, simple)
      else
        string
      end
    end
  end
end
