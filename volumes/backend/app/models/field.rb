class Field < ApplicationRecord
  ACTIVE_PERIOD = 30.days

  has_many :article_fields, dependent: :restrict_with_exception

  scope :active, lambda {
    recent = Article.where(posted_at: ACTIVE_PERIOD.ago..)
    where(id: ArticleField.where(article_id: recent.select(:id)).select(:field_id))
  }

  validates :name, :normalized_name, presence: true

  def self.normalize(name)
    name.unicode_normalize(:nfkc).downcase.gsub(/[[:space:]]/, "")
  end
end
