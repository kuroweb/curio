class Article
  module SocialCount
    # 失敗しても次の1分で動くので、再試行しない。
    class EnqueueSyncJob < ApplicationJob
      def perform
        Enqueuer.call
      end
    end
  end
end
