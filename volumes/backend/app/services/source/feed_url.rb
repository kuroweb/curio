class Source
  class FeedUrl
    MAX_LENGTH = 2000

    def self.call(...)
      new(...).call
    end

    def initialize(value)
      @value = value.to_s.strip
    end

    def call
      raise ArgumentError, "URL を入力してください" if @value.empty?

      uri = parse
      raise ArgumentError, "URL は http:// か https:// で始めてください" unless http?(uri)
      raise ArgumentError, "URL にユーザー名やパスワードを含めないでください" if uri.userinfo

      uri.fragment = nil
      url = uri.to_s
      raise ArgumentError, "URL は#{MAX_LENGTH}文字以内で入力してください" if url.length > MAX_LENGTH

      url
    end

    private

    def http?(uri)
      %w[http https].include?(uri.scheme) && uri.host.present?
    end

    def parse
      URI.parse(@value.ascii_only? ? @value : Addressable::URI.parse(@value).normalize.to_s)
    rescue URI::InvalidURIError, Addressable::URI::InvalidURIError
      raise ArgumentError, "URL の形が正しくありません"
    end
  end
end
