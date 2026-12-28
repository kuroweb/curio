class Article
  module SocialCount
    # 相手サイトが示した数を読む。数として読めなければ nil。
    class Number
      # DB の列に入らない桁の数で、情報源の取得ごと失敗させない。
      FORMAT = /\A\d{1,9}\z/

      def self.call(value)
        value.to_s[FORMAT]&.to_i
      end
    end
  end
end
