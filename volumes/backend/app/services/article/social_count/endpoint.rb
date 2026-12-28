class Article
  module SocialCount
    # 記事1件の数を返す API。どの情報源で見つけた記事でも、記事の URL で決める。
    class Endpoint < Data.define(:article_url, :api_url, :count_path)
      BY_KIND = {
        "zenn_like" => new(article_url: %r{\Ahttps?://zenn\.dev/[^/?#]+/articles/([0-9a-z_-]+)/?(?:[?#]|\z)},
                           api_url: "https://zenn.dev/api/articles/", count_path: %w[article liked_count]),
        "qiita_like" => new(article_url: %r{\Ahttps?://qiita\.com/[^/?#]+/items/([0-9a-f]+)/?(?:[?#]|\z)},
                            api_url: "https://qiita.com/api/v2/items/", count_path: %w[likes_count])
      }.freeze

      def self.kinds_of(article)
        BY_KIND.select { |_, endpoint| endpoint.article_url.match?(article.normalized_url.to_s) }.keys
      end

      def url_for(article)
        "#{api_url}#{article.normalized_url[article_url, 1]}"
      end

      def host
        Site.host_of(api_url)
      end
    end
  end
end
