class Article
  module Saved
    class Writer
      def self.call(...)
        new(...).call
      end

      def initialize(article, saved:)
        @article = article
        @saved = saved
      end

      # 続けて押しても、最初に取っておいた日時を保ち、並びを変えない。
      def call
        @article.with_lock { @article.update!(saved_at: @saved ? @article.saved_at || Time.current : nil) }
      end
    end
  end
end
