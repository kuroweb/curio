class Entry < ApplicationRecord
  belongs_to :source
  belongs_to :article

  validates :identifier, :title, presence: true
end
