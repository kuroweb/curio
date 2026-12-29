class Edition < ApplicationRecord
  TIME_ZONE = "Asia/Tokyo".freeze
  OPENING_HOUR = 6

  has_many :topics, -> { order(:position) }, class_name: "EditionTopic", inverse_of: :edition,
                                             dependent: :restrict_with_exception
  has_many :edition_articles, dependent: :restrict_with_exception
  has_many :llm_calls, dependent: :restrict_with_exception

  enum :status, { composing: "composing", published: "published", no_candidates: "no_candidates",
                  not_configured: "not_configured", failed: "failed" }, scopes: false

  scope :published, -> { where(status: :published) }
  scope :newest_first, -> { order(issued_on: :desc) }

  def self.today
    Time.current.in_time_zone(TIME_ZONE).to_date
  end

  def self.opening_time(issued_on)
    issued_on.in_time_zone(TIME_ZONE).change(hour: OPENING_HOUR)
  end

  def self.opened?
    Time.current >= opening_time(today)
  end

  # 今日の紙面を、これから組むか、組んでいる途中か。候補がない間は、いつ組めるか分からないので含めない。
  def self.awaited?
    return false unless opened?

    edition = find_by(issued_on: today)
    edition.nil? || !(edition.settled? || edition.no_candidates?)
  end

  def previous_issued_on
    self.class.published.where(issued_on: ...issued_on).maximum(:issued_on)
  end

  def next_issued_on
    self.class.published.where(issued_on: (issued_on + 1)..).minimum(:issued_on)
  end

  # その日の間は、組み終えた紙面も、あきらめた結果も変えない。
  def settled?
    published? || failed?
  end
end
