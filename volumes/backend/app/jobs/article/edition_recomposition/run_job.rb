class Article
  module EditionRecomposition
    # 利用者が画面でやり直せるので、再試行しない。
    class RunJob < ApplicationJob
      queue_as :llm
      # Claude Code を同時に何本も起動すると、worker のメモリが足りなくなる。
      limits_concurrency key: "EditionRecomposition", duration: 10.minutes

      def perform(id)
        Runner.call(::EditionRecomposition.find(id))
      end
    end
  end
end
