class Source
  module Crawling
    # 相手サイトが断ったか、読める形式のものがない失敗。1件だけなら異常ではない。
    class UnreadableError < Error
    end
  end
end
