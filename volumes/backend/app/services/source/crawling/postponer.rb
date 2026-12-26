class Source
  module Crawling
    class Postponer
      def self.call(...)
        new(...).call
      end

      def initialize(source, next_fetch_at)
        @source = source
        @next_fetch_at = next_fetch_at
      end

      def call
        @source.with_lock { @source.update!(next_fetch_at: @next_fetch_at, fetch_queued_at: nil) }
      end
    end
  end
end
