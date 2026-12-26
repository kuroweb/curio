class Site < ApplicationRecord
  validates :host, presence: true

  def self.host_of(url)
    URI(url).hostname.downcase.delete_suffix(".")
  end
end
