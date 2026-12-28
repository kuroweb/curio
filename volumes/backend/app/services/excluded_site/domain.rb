class ExcludedSite
  # ドメインか URL から、登録するドメインを取り出す。
  class Domain
    MAX_LENGTH = 253
    SCHEME = %r{\A[a-z][a-z\d+.-]*://}i
    PATTERN = /\A[a-z\d_-]+(\.[a-z\d_-]+)+\z/
    X = "x.com".freeze

    def self.call(...)
      new(...).call
    end

    def initialize(value)
      @value = value.to_s.strip
    end

    def call
      raise ArgumentError, "ドメインか URL を入力してください" if @value.empty?

      domain = host.sub(/\Awww\.(?=[^.]+\.)/, "")
      # X のポストの URL は、twitter.com でも x.com に揃えて保存している。
      domain = X if Source::XPostUrl::HOSTS.match?(domain)
      return domain if PATTERN.match?(domain) && domain.length <= MAX_LENGTH

      raise ArgumentError, "ドメインの形が正しくありません"
    end

    private

    def host
      url = SCHEME.match?(@value) ? @value : "http://#{@value}"
      Addressable::URI.parse(url).normalized_host.to_s.delete_suffix(".")
    rescue Addressable::URI::InvalidURIError
      ""
    end
  end
end
