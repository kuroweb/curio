class ArticleContent < ApplicationRecord
  MAX_READABLE_LENGTH = 20_000

  belongs_to :article

  def longest_body
    [body, page_body].compact.max_by(&:length)
  end

  # 記事を読む画面に出す本文。タグと URL の長さで、文章の短いほうを選ばないようにする。
  def displayed_body
    [body_html, page_body_html || x_post_body].compact.max_by { |html| text_length(html) }
  end

  def displayed_body_truncated?
    text_length(displayed_body) >= MAX_READABLE_LENGTH
  end

  private

  def text_length(html)
    Nokogiri::HTML5.fragment(html).text.length
  end

  # HTML を残す前に読んだポストは、発言者と文が1つの段落になっている。
  def x_post_body
    "<p>#{ERB::Util.h(page_body)}</p>" if page_body && article&.x_post?
  end
end
