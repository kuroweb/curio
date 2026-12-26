class Article
  module DailyPick
    # 失敗しても次の1分で足すので、再試行しない。
    class FillJob < ApplicationJob
      # 選んだ直後に、情報源と一緒に記事が消された。
      discard_on ActiveRecord::InvalidForeignKey

      def perform
        Filler.call
      end
    end
  end
end
