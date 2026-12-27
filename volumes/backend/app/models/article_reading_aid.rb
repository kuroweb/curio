class ArticleReadingAid < ApplicationRecord
  include RequestedRun

  belongs_to :article

  enum :kind, { translation: "translation", detailed_digest: "detailed_digest" }, instance_methods: false, scopes: false

  def self.digest_of(body)
    Digest::SHA256.hexdigest(body.to_s)
  end

  def written_from?(body)
    source_digest == self.class.digest_of(body)
  end
end
