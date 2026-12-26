class Article
  module DailyPick
    # 失敗しても次の1分で足すので、再試行しない。
    class FillJob < ApplicationJob
      def perform
        Filler.call
      end
    end
  end
end
