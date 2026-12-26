class Source
  module Crawling
    # 失敗しても次の1分で動くので、再試行しない。
    class EnqueueSyncJob < ApplicationJob
      def perform
        Source.due.find_each { |source| Enqueuer.call_if_due(source) }
      end
    end
  end
end
