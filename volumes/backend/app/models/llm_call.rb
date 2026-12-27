class LlmCall < ApplicationRecord
  belongs_to :edition, optional: true
  belongs_to :edition_topic, optional: true

  enum :purpose, { edition: "edition", article_digest: "article_digest", topic_deep_dive: "topic_deep_dive",
                   edition_recomposition: "edition_recomposition",
                   recomposed_topic_deep_dive: "recomposed_topic_deep_dive",
                   article_translation: "article_translation",
                   article_detailed_digest: "article_detailed_digest" },
       instance_methods: false, scopes: false

  scope :today, -> { where(created_at: Time.current.in_time_zone(Edition::TIME_ZONE).all_day) }

  validates :model, :prompt_version, presence: true
  validates :edition, presence: true, if: -> { purpose == "edition" }
end
