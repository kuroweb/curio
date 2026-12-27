class EditionRecomposition < ApplicationRecord
  include RequestedRun

  scope :unfinished, -> { where(finished_at: nil) }
  scope :active, -> { unfinished.where("COALESCE(started_at, created_at) >= ?", TIME_LIMIT.ago) }
  scope :interrupted, -> { unfinished.where("COALESCE(started_at, created_at) < ?", TIME_LIMIT.ago) }
end
