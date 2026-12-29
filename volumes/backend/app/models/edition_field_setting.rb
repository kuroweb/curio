class EditionFieldSetting < ApplicationRecord
  SINGLETON_ID = 1

  def self.names
    where(id: SINGLETON_ID).pick(:names) || []
  end
end
