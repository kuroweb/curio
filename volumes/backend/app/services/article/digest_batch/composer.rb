class Article
  module DigestBatch
    class Composer
      DAILY_LIMIT = 93
      # 途中で止まった呼び出しを待つ時間。Llm::Client::TIMEOUT より長くする。
      CALL_LEASE = 10.minutes
      # 利用枠を使い切ったときなどに、1つの記事を渡せる回数を短い時間で使い切らないようにする。
      FAILURE_INTERVAL = 3.hours

      def self.call(...)
        new(...).call
      end

      # 紙面と利用枠を取り合わないよう、紙面を組む時刻を過ぎたら、その日の紙面が決まるまで書かない。
      def call
        return unless Llm::Client.configured?
        return if ::Edition.awaited?

        compose if start_call
      end

      private

      # 同時に2つのジョブが動いても、二重に呼ばない。
      def start_call
        LlmCall.transaction do
          lock_calls
          next if calling? || failed_recently? || exhausted?

          @articles = CandidateSelector.call
          count_attempts
          next if @articles.empty?

          @prompt = Prompt.new(@articles, field_names: Field.active.order(:id).pluck(:name))
          @llm_call = calls.create!(model: Llm::Client::MODEL, prompt_version: @prompt.version)
        end
      end

      # 朝の紙面を組む前は、ロックできる紙面の行がまだない。
      def lock_calls
        LlmCall.connection.execute("SELECT pg_advisory_xact_lock(hashtext('article_digest'))")
      end

      def calls
        LlmCall.where(purpose: "article_digest")
      end

      def calling?
        calls.exists?(finished_at: nil, created_at: CALL_LEASE.ago..)
      end

      # 朝の紙面を組む前の失敗は、次の予定ですぐに渡し直す。
      def failed_recently?
        opening_time = ::Edition.opening_time(::Edition.today)
        calls.where.not(error: nil).exists?(created_at: [FAILURE_INTERVAL.ago, opening_time].max..)
      end

      def exhausted?
        calls.today.count >= DAILY_LIMIT
      end

      # 途中で止まっても同じ記事を渡し続けないよう、先に数える。選んだ直後に、情報源と一緒に消された記事は除く。
      def count_attempts
        ids = Article.where(id: @articles.map(&:id)).order(:id).lock("FOR KEY SHARE").ids
        @articles = @articles.select { |article| ids.include?(article.id) }
        ids.each { |article_id| ArticleDigest.find_or_create_by!(article_id:).increment!(:attempt_count) } # rubocop:disable Rails/SkipsModelValidations -- 検証する項目がない
      end

      def compose
        output = record { request }
        return unless output

        Writer.call(output.items)
        return if output.rejected_ids.empty?

        Rails.logger.warn("要点を使えなかった記事があります（article_id: #{output.rejected_ids.join('、')}）")
      end

      def request
        response = Llm::Client.new(**@prompt.to_h).call
        @llm_call.assign_attributes(response.to_h.except(:output))
        Output.new(response.output, articles: @articles)
      end

      def record
        yield.tap { @llm_call.update!(finished_at: Time.current) }
      rescue Llm::Error, Output::InvalidError => e
        fail_call(e.message)
      rescue StandardError
        fail_call("想定外のエラーで要点を書けませんでした")
        raise
      end

      def fail_call(error)
        Rails.logger.warn("記事の要点を書けませんでした: #{error}")
        @llm_call.update!(error:, finished_at: Time.current)
        nil
      end
    end
  end
end
