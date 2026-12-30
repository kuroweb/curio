class Article
  module FieldDiscovery
    # どのタグも付かなかった記事をまとめて LLM に渡し、新しいタグを探して付ける。
    class Runner
      SIZE = 100

      def self.call(...)
        new(...).call
      end

      # 紙面と利用枠を取り合わないよう、その日の紙面が決まるまで呼ばない。
      def call
        return unless Llm::Client.configured?
        return if ::Edition.awaited?

        discover if start_call
      end

      private

      # 同時に2つのジョブが動いても、二重に呼ばない。
      def start_call
        LlmCall.transaction do
          lock_calls
          next if calls.today.exists? || full?

          @articles = candidates
          next if @articles.size < DigestBatch::FieldRegistry::MIN_ARTICLES

          @prompt = build_prompt
          @llm_call = calls.create!(model: Llm::Client::MODEL, prompt_version: @prompt.version)
        end
      end

      # 除外したタグを渡さないと、毎日同じ名前が返り、1回に足せる数を使ってしまう。
      def build_prompt
        excluded = Field.where(excluded: true)
        Prompt.new(@articles, field_names: Field.active.order(:id).pluck(:name),
                              excluded_field_names: excluded.order(:id).pluck(:name))
      end

      def lock_calls
        LlmCall.connection.execute("SELECT pg_advisory_xact_lock(hashtext('article_field_discovery'))")
      end

      def calls
        LlmCall.where(purpose: "article_field_discovery")
      end

      def full?
        Field.active.count >= DigestBatch::FieldRegistry::LIMIT
      end

      def candidates
        Article.recent.joins(:digest).where.not(article_digests: { labeled_at: nil })
               .where.not(id: ArticleField.select(:article_id))
               .newest_first.limit(SIZE).preload(:digest).to_a
      end

      def discover
        output = record { request }
        Writer.call(output.items) if output
      end

      def request
        response = Llm::Client.new(**@prompt.to_h).call
        @llm_call.assign_attributes(response.to_h.except(:output))
        Output.new(response.output, article_ids: @articles.map(&:id))
      end

      def record
        yield.tap { @llm_call.update!(finished_at: Time.current) }
      rescue Llm::Error, Output::InvalidError => e
        fail_call(e.message)
      rescue StandardError
        fail_call("想定外のエラーでタグを探せませんでした")
        raise
      end

      def fail_call(error)
        Rails.logger.warn("新しいタグを探せませんでした: #{error}")
        @llm_call.update!(error:, finished_at: Time.current)
        nil
      end
    end
  end
end
