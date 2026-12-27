module Api
  module V1
    module Article
      # 日本語訳と詳しい要点に共通の、状況を返す操作と、頼む操作。
      module ReadingAidActions
        def show
          render json: reading_aid_json(article.reading_aids.find_by(kind: kind.name))
        end

        def create
          render json: reading_aid_json(::Article::ReadingAid::Writer.call(article, kind)), status: :accepted
        end

        private

        def article
          @article ||= ::Article.preload(:content).find(params.expect(:article_id))
        end

        # 本文が変わる前に書いたものは、いまの本文と食い違うので返さない。
        def reading_aid_json(aid)
          body = article.content&.displayed_body
          aid = nil unless aid&.written_from?(body)
          { available: kind.available?(body), status: aid&.status, error: aid&.failure,
            remaining_count: kind.remaining_count, **content_json(aid&.content.to_h) }
        end
      end
    end
  end
end
