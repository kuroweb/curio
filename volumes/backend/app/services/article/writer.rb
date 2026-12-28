class Article
  class Writer
    def self.call(...)
      new(...).call
    end

    def initialize(source, items, seen_at:)
      @source = source
      @items = items
      @seen_at = seen_at
    end

    # 同じ記事を載せた別の情報源の保存と重なってもデッドロックしないよう、行を触る順を揃える。
    def call
      @items.sort_by { |item| item.normalized_url.to_s }.count { |item| save_new?(item) }
    end

    private

    def save_new?(item)
      entry = @source.entries.find_or_initialize_by(identifier: item.identifier)
      entry.article ||= find_or_create_article(item)
      entry.first_seen_at ||= @seen_at
      entry.assign_attributes(url: item.url, title: item.title, published_at: item.published_at)
      new_entry = entry.new_record?
      entry.save!
      update_article(entry.article, item)
      new_entry
    end

    def find_or_create_article(item)
      attributes = { title: item.title, published_at: item.published_at, first_seen_at: @seen_at }
      return Article.create!(attributes) unless item.normalized_url

      # ロックせずに読むと、情報源の削除と重なったときに、消える途中の記事に掲載を付けてしまう。
      Article.lock("FOR KEY SHARE").create_with(attributes).find_or_create_by!(normalized_url: item.normalized_url)
    end

    def update_article(article, item)
      # 別の情報源の保存と重なっても、先に確定した掲載を含めて読めるよう、行をロックしてから読む。
      article.lock!("FOR NO KEY UPDATE")
      published_at = article.entries.minimum(:published_at) || article.published_at
      article.update!(title: item.title, published_at:)
      Preview::Writer.call(article, body: item.body, image_url: item.image_url)
      SocialCount::Writer.call(article, item.social_counts, counted_at: @seen_at)
      save_content(article, item) if item.body
      SearchText::Writer.call(article)
    end

    def save_content(article, item)
      attributes = { article_id: article.id, body: item.body, body_html: item.body_html }
      ArticleContent.upsert(attributes, unique_by: :article_id) # rubocop:disable Rails/SkipsModelValidations -- 別の情報源と同時に保存しても1行にする
      BodyImage::Writer.call(ArticleContent.find_by!(article_id: article.id))
    end
  end
end
