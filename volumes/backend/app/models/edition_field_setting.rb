class EditionFieldSetting < ApplicationRecord
  SINGLETON_ID = 1

  def self.fields
    where(id: SINGLETON_ID).pick(:fields)
  end
end
