class Article < ApplicationRecord
  has_one :content, class_name: "ArticleContent", dependent: :restrict_with_exception
  has_many :entries, dependent: :restrict_with_exception

  validates :title, presence: true
end
