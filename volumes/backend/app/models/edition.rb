class Edition < ApplicationRecord
  TIME_ZONE = "Asia/Tokyo".freeze

  has_many :topics, -> { order(:position) }, class_name: "EditionTopic", inverse_of: :edition,
                                             dependent: :restrict_with_exception
  has_many :edition_articles, dependent: :restrict_with_exception
  has_many :llm_calls, dependent: :restrict_with_exception

  enum :status, { composing: "composing", published: "published", not_configured: "not_configured",
                  failed: "failed" }, scopes: false

  scope :newest_first, -> { order(issued_on: :desc) }

  def self.today
    Time.current.in_time_zone(TIME_ZONE).to_date
  end

  def self.latest_published
    newest_first.find_by(status: :published)
  end

  # その日の間は、組み終えた紙面も、あきらめた結果も変えない。
  def settled?
    published? || failed?
  end
end
