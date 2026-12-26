class Edition < ApplicationRecord
  has_many :topics, -> { order(:position) }, class_name: "EditionTopic", inverse_of: :edition,
                                             dependent: :restrict_with_exception
  has_many :edition_articles, dependent: :restrict_with_exception
  has_many :llm_calls, dependent: :restrict_with_exception

  enum :status, { composing: "composing", published: "published", not_configured: "not_configured",
                  limit_reached: "limit_reached", failed: "failed" }, scopes: false

  # その日の間は、組み終えた紙面も、あきらめた結果も変えない。
  def settled?
    published? || failed?
  end
end
