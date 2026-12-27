class Source
  # X のポストの URL を、同じポストなら同じ形にする。ポストの URL でなければ nil を返す。
  class XPostUrl
    PREFIX = "https://x.com/i/status/".freeze
    HOSTS = /\A((www|mobile|m)\.)?(x|twitter)\.com\z/
    PATH = %r{\A/(?:\w+|i/web)/status(?:es)?/(?<id>\d+)(?:/|\z)}

    def self.call(...)
      new(...).call
    end

    def initialize(url)
      @uri = Addressable::URI.parse(url)
    end

    # 名前は変えられ、大文字と小文字の違いもあるので、ID だけで見分ける。
    def call
      id = PATH.match(@uri.path)&.[](:id) if HOSTS.match?(@uri.normalized_host.to_s)
      id && "#{PREFIX}#{id}"
    end
  end
end
