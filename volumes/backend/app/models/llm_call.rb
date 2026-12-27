class LlmCall < ApplicationRecord
  belongs_to :edition, optional: true
  belongs_to :edition_topic, optional: true

  enum :purpose, { edition: "edition", article_digest: "article_digest", topic_deep_dive: "topic_deep_dive" },
       instance_methods: false, scopes: false

  validates :model, :prompt_version, presence: true
  validates :edition, presence: true, if: -> { purpose == "edition" }
end
