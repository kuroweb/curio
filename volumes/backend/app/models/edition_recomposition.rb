class EditionRecomposition < ApplicationRecord
  # 順番を待つ時間も含めて、これより長く終わらなければ、途中で止まったとみなす。
  TIME_LIMIT = 30.minutes

  scope :unfinished, -> { where(finished_at: nil) }
  scope :active, -> { unfinished.where(created_at: TIME_LIMIT.ago..) }
  scope :interrupted, -> { unfinished.where(created_at: ...TIME_LIMIT.ago) }

  def interrupted?
    finished_at.nil? && created_at < TIME_LIMIT.ago
  end

  def failure
    interrupted? ? "途中で止まりました" : error
  end

  def status
    return "failed" if failure
    return "succeeded" if finished_at

    started_at ? "running" : "queued"
  end
end
