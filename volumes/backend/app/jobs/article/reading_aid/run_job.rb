class Article
  module ReadingAid
    # 利用者が画面でやり直せるので、再試行しない。
    class RunJob < ApplicationJob
      EDITION_WAIT = 1.minute

      queue_as :llm
      # 人が画面で待っているので、並んでいる深掘りより先に動かす。
      queue_with_priority(-1)
      # Claude Code を同時に何本も起動すると、worker のメモリが足りなくなるので、DeepDive::ComposeJob と合わせて1つにする。
      limits_concurrency key: "ArticleReading", group: "Llm", duration: 10.minutes
      # 待つ間に、本文が変わって頼み直されるか、情報源と一緒に記事が消えることがある。
      discard_on ActiveRecord::RecordNotFound

      # 利用枠とメモリを、朝の紙面に先に使わせる。
      def perform(id)
        aid = ArticleReadingAid.find(id)
        waiting = Llm::Client.configured? && ::Edition.awaited? && !aid.interrupted?
        return self.class.set(wait: EDITION_WAIT).perform_later(id) if waiting

        Runner.call(aid)
      end
    end
  end
end
