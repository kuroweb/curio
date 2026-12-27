class ArticleDigest < ApplicationRecord
  belongs_to :article

  enum :kind, { release: "release", incident: "incident", news: "news", guide: "guide", experience: "experience",
                opinion: "opinion", research: "research", tool: "tool" }, instance_methods: false, scopes: false
end
