class Article
  module Edition
    # LLM の出力を検査し、紙面の話題の並びにする。
    class Layout
      class InvalidError < StandardError; end

      Topic = Data.define(:section, :headline, :summary, :reason, :article_ids)

      MAIN_LIMIT = 4
      # 指示した文字数を少し超えただけで紙面を捨てないよう、指示より長くする。
      MAX_LENGTHS = { headline: 60, summary: 200, reason: 100 }.freeze
      # 制御文字、文字化け、文字の向きを変える文字。
      BROKEN_TEXT = /[[:cntrl:]\u{FFFD}\u{202A}-\u{202E}\u{2066}-\u{2069}]/

      attr_reader :topics, :dropped_ids

      def initialize(text, candidate_ids:)
        output = JSON.parse(text.to_s, symbolize_names: true)
        validate_shape(output)
        @topics = build_topics(output)
        @dropped_ids = output[:dropped]
        validate_ids(candidate_ids)
      rescue JSON::ParserError
        raise InvalidError, "出力が JSON ではありません", cause: nil
      end

      private

      def validate_shape(output)
        valid = output.is_a?(Hash) && output.key?(:front) &&
                output.values_at(:main, :briefs, :dropped).all?(Array)
        raise InvalidError, "出力の形が違います" unless valid
        raise InvalidError, "主な話題が多すぎます" if output[:main].size > MAIN_LIMIT
      end

      def build_topics(output)
        [output[:front]].compact.map { |topic| build_topic("front", topic) } +
          output[:main].map { |topic| build_topic("main", topic) } +
          output[:briefs].map { |topic| build_topic("brief", topic) }
      end

      def build_topic(section, topic)
        raise InvalidError, "出力の形が違います" unless topic.is_a?(Hash)

        article_ids = topic[:article_ids]
        raise InvalidError, "記事のない話題があります" unless article_ids.is_a?(Array) && article_ids.any?

        brief = section == "brief"
        Topic.new(section:, article_ids:, headline: text_of(topic, :headline),
                  summary: brief ? nil : text_of(topic, :summary), reason: brief ? nil : text_of(topic, :reason))
      end

      def text_of(topic, name)
        text = topic[name]
        raise InvalidError, "#{name} がありません" unless text.is_a?(String) && text.present?

        text = text.strip
        raise InvalidError, "#{name} が長すぎます" if text.length > MAX_LENGTHS.fetch(name)
        raise InvalidError, "#{name} に使えない文字があります" if BROKEN_TEXT.match?(text)

        text
      end

      def validate_ids(candidate_ids)
        ids = @topics.flat_map(&:article_ids) + @dropped_ids
        raise InvalidError, "候補にない記事があります" if (ids - candidate_ids).any?
        raise InvalidError, "同じ記事が2か所にあります" if ids.uniq.size != ids.size
        raise InvalidError, "抜けた記事があります" if (candidate_ids - ids).any?
      end
    end
  end
end
