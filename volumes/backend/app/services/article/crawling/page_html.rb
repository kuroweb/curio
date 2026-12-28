class Article
  module Crawling
    # 記事のページから、記事を読む画面に出す本文の HTML を作る。
    class PageHtml
      # 取り出す範囲を決めるために消す要素も画面には出すことがあるので、手を加える前の HTML を写しておく。
      def initialize(html, base:)
        @original = html.dup
        @base = base
        @originals = html.css("*").zip(@original.css("*")).to_h { |node, original| [node.pointer_id, original] }
      end

      def call(nodes)
        next_url = TogetterPosts.next_url(@original, base: @base)
        root = TogetterPosts.call(@original) || BodyRange.call(originals(nodes))
        { html: BodyHtml.call(root, base: @base), next_url: }
      end

      private

      def originals(nodes)
        nodes.filter_map { |node| @originals[node.pointer_id] }
      end
    end
  end
end
