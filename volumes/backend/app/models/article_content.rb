class ArticleContent < ApplicationRecord
  MAX_READABLE_LENGTH = 20_000
  # 段落の行頭には \ を付けるので、画像の行だけに当てはまる。
  IMAGE_LINE = /\A!\[/
  # コードの中の行は、画像の行と同じ形でも、画像ではない。
  CODE_OR_IMAGE = /^(?<fence>`{3,})$.*?(?:^\k<fence>$|\z)|^!\[[^\n]*\n?/m

  belongs_to :article

  def self.without_images(body)
    body.gsub(CODE_OR_IMAGE) { |matched| matched.start_with?("`") ? matched : "" }
  end

  def longest_body
    [body, page_body].compact.max_by(&:length)
  end

  # 記事を読む画面に出す本文。画像の URL の長さで、文章の短いほうを選ばないようにする。
  def displayed_body
    [readable_body, page_readable_body || x_post_body].compact
                                                      .max_by { |body| self.class.without_images(body).length }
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
