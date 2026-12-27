class ArticlePreview < ApplicationRecord
  belongs_to :article

  scope :due, lambda {
    in_enabled_source = Entry.joins(:source).where(sources: { enabled: true })
    page_unreadable = Entry.joins(:source).where(sources: { read_article_pages: false })
    where(next_fetch_at: ..Time.current)
      .where(article_id: Article.recent.where(id: in_enabled_source.select(:article_id)).select(:id))
      .and(where.not(image_url: nil).or(where.not(article_id: page_unreadable.select(:article_id)))
                .or(where(article_id: Article.recent.x_posts.select(:id))))
  }

  # 次に取りに行く URL。取りに行くものがなければ nil。
  def target_url
    page_needed? ? page_url : image_url
  end

  def page_needed?
    page_read_at.nil? && (excerpt.nil? || image_url.nil?) && page_readable?
  end

  private

  def page_url
    article.x_post? ? Article::Crawling::XPostParser.url_for(article.normalized_url) : article.url
  end

  # 複数の情報源に載った記事では、1つでも読まない設定なら読まない。
  # Hacker News の投稿のページには、画像がなく、ほかの人のコメントが並ぶ。
  # 読まない設定は、リンク先のページのためのもので、X のポストは決まった入口だけで読む。
  def page_readable?
    return true if article.x_post?

    url = article.url
    url.present? && !url.start_with?(Source::Crawling::HackerNewsParser::ITEM_URL) &&
      article.entries.all? { |entry| entry.source.read_article_pages? }
  end
end
