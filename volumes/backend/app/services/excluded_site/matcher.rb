class ExcludedSite
  class Matcher
    def initialize
      @suffixes = ExcludedSite.pluck(:domain).map { |domain| ".#{domain}" }
    end

    def match?(url)
      return false if url.nil? || @suffixes.empty?

      ".#{Addressable::URI.parse(url).host}".end_with?(*@suffixes)
    end
  end
end
