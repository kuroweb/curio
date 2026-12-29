class Article
  module FieldDiscovery
    # 渡した記事は次の日も候補に残るので、失敗しても再試行しない。
    class RunJob < ApplicationJob
      queue_as :llm
      limits_concurrency(**DigestBatch::ComposeJob::CONCURRENCY)

      def perform
        Runner.call
      end
    end
  end
end
