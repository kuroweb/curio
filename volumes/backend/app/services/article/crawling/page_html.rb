class Article
  module Crawling
    # 記事のページから、記事を読む画面に出す本文の HTML を作る。
    class PageHtml
      # 取り出す範囲を決めるために消す要素も画面には出すことがあるので、手を加える前の HTML を写しておく。
      def initialize(html, base:)
        @original = html.dup
        @base = base
        @title = html.at_css("title")&.text.to_s.squish
        @originals = html.css("*").zip(@original.css("*")).to_h { |node, original| [node.pointer_id, original] }
      end

      def call(nodes)
        next_url = TogetterPosts.next_url(@original, base: @base)
        root = TogetterPosts.call(@original) || BodyRange.call(originals(without_title(nodes)))
        { html: BodyHtml.call(root, base: @base), next_url: }
      end

      private

      def originals(nodes)
        nodes.filter_map { |node| @originals[node.pointer_id] }
      end

      # 題名と、題名と書き出しの間の投稿者や日付は、画面で本文の外に出す。
      def without_title(nodes)
        index = nodes.index { |node| node.name == "h1" && @title.include?(node.text.squish) }
        index ? nodes.drop(index + 1) : nodes
      end
    end
  end
end
