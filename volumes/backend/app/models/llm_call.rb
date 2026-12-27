class LlmCall < ApplicationRecord
  belongs_to :edition

  validates :model, :prompt_version, presence: true
end
