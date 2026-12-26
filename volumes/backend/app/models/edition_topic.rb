class EditionTopic < ApplicationRecord
  belongs_to :edition
  has_many :edition_articles, -> { order(:position) }, inverse_of: :edition_topic, dependent: :restrict_with_exception
  has_many :articles, through: :edition_articles

  enum :section, { front: "front", main: "main", brief: "brief" }, instance_methods: false, scopes: false

  validates :headline, presence: true
end
