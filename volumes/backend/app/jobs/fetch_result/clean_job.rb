class FetchResult
  # 失敗しても次の定期実行で消すので、再試行しない。
  class CleanJob < ApplicationJob
    def perform
      Cleaner.call
    end
  end
end
