class Article
  module Crawling
    # 失敗しても次の1分で動くので、再試行しない。
    class EnqueueSyncPreviewJob < ApplicationJob
      def perform
        Enqueuer.call
      end
    end
  end
end
