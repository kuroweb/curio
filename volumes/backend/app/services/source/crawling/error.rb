class Source
  module Crawling
    # message は画面にそのまま表示する。
    class Error < StandardError
      attr_reader :retry_at

      def initialize(message, retry_at: nil)
        @retry_at = retry_at
        super(message)
      end
    end
  end
end
