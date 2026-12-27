class ArticlePreview < ApplicationRecord
  # RSS の本文がこれより短ければ、LLM に渡す材料には足りない。
  MIN_BODY_LENGTH = 1000

  belongs_to :article

  scope :due, lambda {
    in_enabled_source = Entry.joins(:source).where(sources: { enabled: true })
    where(next_fetch_at: ..Time.current)
      .where(article_id: Article.recent.where(id: in_enabled_source.select(:article_id)).select(:id))
      .and(where.not(image_url: nil).or(page_allowed))
  }
  scope :page_allowed, lambda {
    where.not(article_id: Entry.joins(:source).where(sources: { read_article_pages: false }).select(:article_id))
         .or(where(article_id: Article.recent.x_posts.select(:id)))
  }
  scope :insufficient, lambda {
    left_joins(article: :content)
      .where("article_previews.excerpt IS NULL OR article_previews.image_url IS NULL OR " \
             "COALESCE(char_length(article_contents.body), 0) < ?", MIN_BODY_LENGTH)
  }

  # 次に取りに行く URL。取りに行くものがなければ nil。
  def target_url
    return page_url if page_needed?

    next_page_needed? ? next_page_url : image_url
  end

  def page_needed?
    unread = reread_requested? ? next_page_url.nil? : page_read_at.nil? && insufficient?
    unread && page_readable?
  end

  def next_page_needed?
    next_page_url.present? && page_readable?
  end

  # ページを1つ読み終えたあとの予定。読み直しでは、画像を取り直さない。
  def plan_next_fetch
    url = reread_requested? ? next_page_url : target_url
    assign_attributes(next_fetch_at: url && Time.current, reread_requested: reread_requested? && url.present?)
  end

  private

  def insufficient?
    excerpt.nil? || image_url.nil? || article.content&.body.to_s.length < MIN_BODY_LENGTH
  end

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
