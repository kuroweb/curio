class ArticleContent < ApplicationRecord
  MAX_READABLE_LENGTH = 20_000

  belongs_to :article

  def longest_body
    [body, page_body].compact.max_by(&:length)
  end

  # 記事を読む画面に出す本文。
  def displayed_body
    [readable_body, page_readable_body || x_post_body].compact.max_by(&:length)
  end

  def displayed_body_truncated?
    displayed_body.to_s.length >= MAX_READABLE_LENGTH
  end

  private

  # ポストの文は1つの段落で、LLM に渡す本文でも形が崩れない。
  def x_post_body
    page_body if article&.x_post?
  end
end
