class EditionTopic < ApplicationRecord
  belongs_to :edition
  has_many :edition_articles, -> { order(:position) }, inverse_of: :edition_topic, dependent: :restrict_with_exception
  has_many :articles, through: :edition_articles

  has_one :deep_dive, dependent: :restrict_with_exception
  has_one :llm_call, dependent: :restrict_with_exception

  enum :section, { front: "front", main: "main", brief: "brief" }, instance_methods: false, scopes: false

  # 載せた記事が情報源と一緒にすべて消えた話題は、開く先がないので出さない。
  scope :with_articles, -> { where(id: EditionArticle.where.not(edition_topic_id: nil).select(:edition_topic_id)) }

  validates :headline, presence: true
end
