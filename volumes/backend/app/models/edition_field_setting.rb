class EditionFieldSetting < ApplicationRecord
  SINGLETON_ID = 1

  def self.fields
    where(id: SINGLETON_ID).pick(:fields)
  end

  def self.default_fields
    ENV["EDITION_FIELDS"].presence
  end
end
