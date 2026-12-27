class Article
  module Edition
    class Publisher
      def self.call(...)
        new(...).call
      end

      def initialize(edition, selection, topics: [], replace: false)
        @edition = edition
        @selection = selection
        @topics = topics
        @replace = replace
      end

      def call
        @edition.with_lock do
          next if @edition.settled? && !@replace

          rows = candidate_rows
          clear if @replace
          @topics.each { |topic| add_topic(topic, rows) }
          EditionArticle.insert_all!(rows.values) if rows.any? # rubocop:disable Rails/SkipsModelValidations -- 候補をまとめて入れる
          @edition.published!
          enqueue_deep_dives
        end
      end

      private

      # 深掘りの回数を数え続けられるよう、呼び出しの記録は残す。
      def clear
        topic_ids = @edition.topics.lock.ids
        LlmCall.where(edition_topic_id: topic_ids).update_all(edition_topic_id: nil) # rubocop:disable Rails/SkipsModelValidations -- 消す話題への参照だけを外す
        ::DeepDive.where(edition_topic_id: topic_ids).delete_all
        EditionArticle.where(edition_id: @edition.id).delete_all
        EditionTopic.where(id: topic_ids).delete_all
      end

      # LLM を待つ間に、情報源と一緒に消された記事は除く。
      def candidate_rows
        candidate_ids = @selection.articles.map(&:id)
        ids = Article.where(id: candidate_ids + @selection.omitted_ids).order(:id).lock("FOR KEY SHARE").pluck(:id)
        ids.index_with do |id|
          { edition_id: @edition.id, article_id: id, edition_topic_id: nil, position: nil,
            omitted: candidate_ids.exclude?(id) }
        end
      end

      def add_topic(topic, rows)
        article_ids = openable_first(topic.article_ids.select { |id| rows.key?(id) })
        return if article_ids.empty?

        edition_topic_id = create_topic(topic).id
        article_ids.each.with_index(1) { |id, position| rows[id].merge!(edition_topic_id:, position:) }
      end

      def create_topic(topic)
        @edition.topics.create!(**topic.to_h.except(:article_ids), position: @edition.topics.count + 1)
      end

      def enqueue_deep_dives
        ids = @edition.topics.where(section: %w[front main]).ids
        options = @replace ? { recomposed: true } : {}
        ids.each { |id| DeepDive::ComposeJob.perform_later(id, **options) }
      end

      # 代表の記事は、元のページを開けるものにする。
      def openable_first(ids)
        ids.partition { |id| articles_by_id.fetch(id).url }.flatten
      end

      def articles_by_id
        @articles_by_id ||= @selection.articles.index_by(&:id)
      end
    end
  end
end
