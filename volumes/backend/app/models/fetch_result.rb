class FetchResult < ApplicationRecord
  RETENTION = 90.days

  belongs_to :source

  scope :expired, -> { where(fetched_at: ...RETENTION.ago) }
end
