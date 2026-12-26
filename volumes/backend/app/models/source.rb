class Source < ApplicationRecord
  FETCH_QUEUE_TIMEOUT = 10.minutes

  has_many :entries, dependent: :restrict_with_exception
  has_many :fetch_results, dependent: :restrict_with_exception
  has_many :fetch_histories, dependent: :restrict_with_exception

  validates :name, :url, presence: true

  scope :due, -> { where(enabled: true, next_fetch_at: ..Time.current) }

  def due?
    enabled? && next_fetch_at <= Time.current
  end

  # worker が強制終了するとジョブが消えたことを記録できないので、古い登録は待っていないとみなす。
  def fetch_queued?
    fetch_queued_at.present? && fetch_queued_at > FETCH_QUEUE_TIMEOUT.ago
  end
end
