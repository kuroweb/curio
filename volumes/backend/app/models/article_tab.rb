class ArticleTab < ApplicationRecord
  has_many :article_tab_fields, dependent: :delete_all
  has_many :fields, -> { order(:normalized_name) }, through: :article_tab_fields
  has_many :article_tab_sources, dependent: :delete_all
  has_many :sources, -> { order(:id) }, through: :article_tab_sources

  validates :name, presence: true
end
