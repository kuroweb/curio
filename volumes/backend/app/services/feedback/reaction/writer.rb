module Feedback
  module Reaction
    class Writer
      def self.call(...)
        new(...).call
      end

      def initialize(article_id:, kind:)
        @article_id = article_id
        @kind = kind
      end

      def call
        raise ArgumentError, "反応の種類が正しくありません" unless ::Reaction.kinds.key?(@kind)

        article = Article.find(@article_id)
        # 続けて押しても、最後の記録と既読の状態が食い違わないようにする。
        article.with_lock do
          article.update!(read_at: @kind == "unread" ? nil : article.read_at || Time.current)
          article.reactions.create!(kind: @kind)
        end
      end
    end
  end
end
