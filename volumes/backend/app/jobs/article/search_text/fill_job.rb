class Article
  module SearchText
    # 失敗しても次の1分で作るので、再試行しない。
    class FillJob < ApplicationJob
      def perform
        Filler.call
      end
    end
  end
end
