module Api
  module V1
    module Article
      module EditionJson
        include ArticleJson

        ARTICLE_ASSOCIATIONS = [:preview, :thumbnail, { entries: :source }].freeze

        private

        def edition_json(edition)
          links = edition.edition_articles.preload(article: ARTICLE_ASSOCIATIONS).order(:position, :article_id)
          candidates = links.where(omitted: false).to_a
          by_topic = candidates.group_by(&:edition_topic_id)
          { candidate_count: candidates.size, omitted_count: links.where(omitted: true).count,
            topics: topics_json(edition, by_topic),
            dropped_articles: by_topic.fetch(nil, []).map { |link| article_json(link.article) } }
        end

        # 載せた記事が情報源と一緒にすべて消えた話題は、開く先がないので出さない。
        def topics_json(edition, by_topic)
          edition.topics.filter_map do |topic|
            links = by_topic[topic.id]
            next unless links

            topic.as_json(only: %w[id section headline summary reason])
                 .merge("articles" => links.map { |link| article_json(link.article) })
          end
        end
      end
    end
  end
end
