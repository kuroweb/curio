class Field < ApplicationRecord
  ACTIVE_PERIOD = 30.days

  has_many :article_fields, dependent: :restrict_with_exception
  has_many :aliases, -> { order(:normalized_name) }, class_name: "FieldAlias", inverse_of: :field,
                                                     dependent: :restrict_with_exception

  scope :shown, -> { where(excluded_at: nil) }
  scope :excluded, -> { where.not(excluded_at: nil) }
  scope :active, lambda {
    recent = Article.where(posted_at: ACTIVE_PERIOD.ago..)
    shown.where(id: ArticleField.where(article_id: recent.select(:id)).select(:field_id))
  }

  validates :name, :normalized_name, presence: true

  def self.normalize(name)
    name.unicode_normalize(:nfkc).downcase.gsub(/[[:space:]]/, "")
  end

  # 正規化した名前ごとの分野。変える前の名前と、まとめて無くなった名前からも引く。外した分野も含む。
  def self.named(names)
    normalized_names = names.map { |name| normalize(name) }
    aliases = FieldAlias.where(normalized_name: normalized_names).preload(:field)
    where(normalized_name: normalized_names).index_by(&:normalized_name)
                                            .merge(aliases.to_h { |item| [item.normalized_name, item.field] })
  end

  # 同じ名前が2つの分野にまたがらないよう、名前を足す、変える、まとめる処理を1つずつ動かす。
  def self.lock_names
    connection.execute("SELECT pg_advisory_xact_lock(hashtext('field_names'))")
  end

  # 記事に付ける間に、分野がまとめられて無くなるのを防ぐ。
  def self.lock_names_shared
    connection.execute("SELECT pg_advisory_xact_lock_shared(hashtext('field_names'))")
  end

  def excluded?
    excluded_at.present?
  end
end
