class TrialFetch < ApplicationRecord
  RETENTION = 1.day

  validates :url, presence: true

  scope :expired, -> { where(created_at: ...RETENTION.ago) }
end
