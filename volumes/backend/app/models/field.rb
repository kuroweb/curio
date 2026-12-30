class Field < ApplicationRecord
  ACTIVE_PERIOD = 30.days

  has_many :article_fields, dependent: :restrict_with_exception

  # 利用者が足した分野を LLM が選べるよう、記事がまだなくても、作ってから同じ日数は有効とする。
  scope :active, lambda {
    recent = Article.where(posted_at: ACTIVE_PERIOD.ago..)
    labeled = where(id: ArticleField.where(article_id: recent.select(:id)).select(:field_id))
    where(excluded: false).merge(labeled.or(where(created_at: ACTIVE_PERIOD.ago..)))
  }

  scope :in_tabs, -> { where.not(tab_position: nil).order(:tab_position) }

  validates :name, :normalized_name, presence: true

  def self.normalize(name)
    name.unicode_normalize(:nfkc).downcase.gsub(/[[:space:]]/, "")
  end
end
