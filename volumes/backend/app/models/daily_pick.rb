class DailyPick < ApplicationRecord
  TIME_ZONE = "Asia/Tokyo".freeze

  belongs_to :article

  def self.today
    Time.current.in_time_zone(TIME_ZONE).to_date
  end
end
