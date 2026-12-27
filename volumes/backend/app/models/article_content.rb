class ArticleContent < ApplicationRecord
  MAX_READABLE_LENGTH = 20_000
  # 段落の行頭には \ を付けるので、画像の行だけに当てはまる。
  IMAGE_LINE = /\A!\[/

  belongs_to :article

  def self.without_images(body)
    body.lines.grep_v(IMAGE_LINE).join
  end

  def longest_body
    [body, page_body].compact.max_by(&:length)
  end

  # 記事を読む画面に出す本文。画像の URL の長さで、文章の短いほうを選ばないようにする。
  def displayed_body
    [readable_body, page_readable_body || page_body].compact
                                                    .max_by { |body| self.class.without_images(body).length }
  end

  def displayed_body_truncated?
    displayed_body.to_s.length >= MAX_READABLE_LENGTH
  end
end
