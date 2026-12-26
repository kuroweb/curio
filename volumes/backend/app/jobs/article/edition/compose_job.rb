class Article
  module Edition
    # 失敗しても次の5分で組み直すので、再試行しない。組み直す回数は Composer が DB で数える。
    class ComposeJob < ApplicationJob
      queue_as :llm

      def perform
        Composer.call
      end
    end
  end
end
