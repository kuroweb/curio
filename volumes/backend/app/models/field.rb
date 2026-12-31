class Field < ApplicationRecord
  ACTIVE_PERIOD = 30.days

  # 次のリリースで消す列。書くと、消したあとに、この版がタグを足せなくなる。
  self.ignored_columns += %w[tab_position]

  has_many :article_fields, dependent: :restrict_with_exception

  # 利用者が足したタグを LLM が選べるよう、記事がまだなくても、作ってから同じ日数は有効とする。
  scope :active, lambda {
    recent = Article.where(posted_at: ACTIVE_PERIOD.ago..)
    labeled = where(id: ArticleField.where(article_id: recent.select(:id)).select(:field_id))
    where(excluded: false).merge(labeled.or(where(created_at: ACTIVE_PERIOD.ago..)))
  }

  validates :name, :normalized_name, presence: true

  def self.normalize(name)
    name.unicode_normalize(:nfkc).downcase.gsub(/[[:space:]]/, "")
  end
end
