class Reaction < ApplicationRecord
  belongs_to :article

  enum :kind, { opened: "opened", read: "read", unread: "unread" }, instance_methods: false, scopes: false
end
