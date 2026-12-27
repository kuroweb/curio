class Article
  module DigestBatch
    # 失敗した記事は次の定期実行で渡し直すので、再試行しない。渡し直す回数は Composer が DB で数える。
    class ComposeJob < ApplicationJob
      queue_as :llm

      def perform
        Composer.call
      end
    end
  end
end
