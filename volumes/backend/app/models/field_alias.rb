class FieldAlias < ApplicationRecord
  belongs_to :field

  validates :name, :normalized_name, presence: true
end
