class LlmCall < ApplicationRecord
  belongs_to :edition

  validates :model, :prompt_version, :reserved_usd, presence: true
end
