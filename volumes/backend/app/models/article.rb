class Article < ApplicationRecord
  has_one :content, class_name: "ArticleContent", dependent: :restrict_with_exception
  has_many :entries, dependent: :restrict_with_exception
  has_many :reactions, dependent: :restrict_with_exception
  has_many :daily_picks, class_name: "::DailyPick", dependent: :restrict_with_exception

  validates :title, presence: true

  scope :newest_first, -> { order(posted_at: :desc, id: :desc) }
  # 複数の記事をまとめてロックするときは、Article::Writer が保存する順に揃え、デッドロックを防ぐ。
  scope :in_lock_order, -> { order(Arel.sql(%(COALESCE(normalized_url, '') COLLATE "C")), :id) }
  scope :unread, -> { where(read_at: nil) }
  scope :in_source, ->(source_id) { where(id: Entry.where(source_id:).select(:article_id)) }
  scope :only_in_source, lambda { |source_id|
    others = Entry.where.not(source_id:).where("entries.article_id = articles.id")
    in_source(source_id).where.not(others.arel.exists)
  }
end
