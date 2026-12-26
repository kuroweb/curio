class Source
  module Crawling
    class Postponer
      def self.call(...)
        new(...).call
      end

      def initialize(source, attributes)
        @source = source
        @attributes = attributes
      end

      def call
        @source.with_lock { @source.update!(@attributes) }
      end
    end
  end
end
