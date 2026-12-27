class ArticleContent < ApplicationRecord
  MAX_READABLE_LENGTH = 20_000

  belongs_to :article

  def longest_body
    [body, page_body].compact.max_by(&:length)
  end

  # 記事を読む画面に出す本文。訳すときも、画面と同じこの本文を使う。
  def displayed_body
    [readable_body, page_readable_body || page_body].compact.max_by(&:length)
  end

  def displayed_body_truncated?
    displayed_body.to_s.length >= MAX_READABLE_LENGTH
  end
end
