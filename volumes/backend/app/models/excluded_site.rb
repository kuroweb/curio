class ExcludedSite < ApplicationRecord
  validates :domain, presence: true
end
