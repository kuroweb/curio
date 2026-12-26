class FetchHistory < ApplicationRecord
  belongs_to :source

  enum :result, { changed: "changed", unchanged: "unchanged", failed: "failed" }, instance_methods: false, scopes: false
end
