class EditionArticle < ApplicationRecord
  belongs_to :edition
  belongs_to :article
  belongs_to :edition_topic, optional: true
end
