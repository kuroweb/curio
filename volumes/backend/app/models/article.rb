class Article < ApplicationRecord
  RECENT_PERIOD = 7.days
  # 一覧に出す項目を、記事ごとに読まないためのもの。
  LISTED_ASSOCIATIONS = [:preview, :digest, :thumbnail, :fields, :social_counts, { entries: :source }].freeze

  HOST = "substring(articles.normalized_url FROM '^https?://(?:[^/?#@]*@)?([^/?#:]+)')".freeze

  has_one :content, class_name: "ArticleContent", dependent: :restrict_with_exception
  has_one :preview, class_name: "ArticlePreview", dependent: :restrict_with_exception
  has_one :digest, class_name: "ArticleDigest", dependent: :restrict_with_exception
  has_one :thumbnail, -> { select(:id, :article_id) }, class_name: "ArticleThumbnail",
                                                       inverse_of: :article,
                                                       dependent: :restrict_with_exception
  has_one :search_text, class_name: "ArticleSearchText", dependent: :restrict_with_exception
  has_many :article_fields, -> { order(:position) }, inverse_of: :article, dependent: :restrict_with_exception
  has_many :fields, -> { where(excluded: false) }, through: :article_fields
  has_many :entries, dependent: :restrict_with_exception
  has_many :reactions, dependent: :restrict_with_exception
  has_many :images, class_name: "ArticleImage", dependent: :restrict_with_exception
  has_many :social_counts, class_name: "ArticleSocialCount", dependent: :restrict_with_exception
  has_many :reading_aids, class_name: "ArticleReadingAid", dependent: :restrict_with_exception
  has_many :edition_articles, dependent: :restrict_with_exception

  validates :title, presence: true

  scope :newest_first, -> { order(posted_at: :desc, id: :desc) }
  scope :unread, -> { where(read_at: nil) }
  scope :saved, -> { where.not(saved_at: nil) }
  scope :recent, -> { where(posted_at: RECENT_PERIOD.ago..) }
  # 休止中の情報源だけに載った記事のためには、相手サイトに取りに行かない。
  scope :in_enabled_source, -> { where(id: Entry.joins(:source).where(sources: { enabled: true }).select(:article_id)) }
  scope :fetchable, -> { recent.in_enabled_source }
  scope :x_posts, -> { where("articles.normalized_url LIKE ?", "#{Source::XPostUrl::PREFIX}%") }
  scope :in_source, ->(source_id) { where(id: Entry.where(source_id:).select(:article_id)) }
  scope :in_domain, lambda { |domain|
    where("'.' || #{HOST} LIKE :pattern", pattern: "%.#{sanitize_sql_like(domain)}")
  }
  scope :in_field, ->(field_id) { where(id: ArticleField.where(field_id:).select(:article_id)) }
  scope :in_tab, lambda { |article_tab_id|
    fields = ArticleTabField.where(article_tab_id:).select(:field_id)
    sources = ArticleTabSource.where(article_tab_id:).select(:source_id)
    in_field(fields).or(in_source(sources))
  }
  scope :only_in_source, lambda { |source_id|
    others = Entry.where.not(source_id:).where("entries.article_id = articles.id")
    in_source(source_id).where.not(others.arel.exists)
  }

  def longest_text
    content&.longest_body || preview&.excerpt
  end

  def x_post?
    normalized_url.to_s.start_with?(Source::XPostUrl::PREFIX)
  end

  def url
    entries.sort_by(&:id).filter_map(&:url).first
  end
end
