class Article
  module DigestBatch
    # 失敗した記事は次の定期実行で渡し直すので、再試行しない。渡し直す回数は Composer が DB で数える。
    class ComposeJob < ApplicationJob
      # タグを探す呼び出しと同時に、利用枠と worker のメモリを使わないようにする。
      CONCURRENCY = { key: "ArticleDigest", group: "Llm", duration: 10.minutes }.freeze

      queue_as :llm
      limits_concurrency(**CONCURRENCY)

      def perform
        Composer.call
      end
    end
  end
end
