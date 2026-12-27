class EditionRecomposition < ApplicationRecord
  # 順番を待つ時間と実行の時間のそれぞれが、これより長ければ、途中で止まったとみなす。Llm::Client::TIMEOUT より長くする。
  TIME_LIMIT = 30.minutes

  scope :unfinished, -> { where(finished_at: nil) }
  scope :active, -> { unfinished.where("COALESCE(started_at, created_at) >= ?", TIME_LIMIT.ago) }
  scope :interrupted, -> { unfinished.where("COALESCE(started_at, created_at) < ?", TIME_LIMIT.ago) }

  def interrupted?
    finished_at.nil? && (started_at || created_at) < TIME_LIMIT.ago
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
