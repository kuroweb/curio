class Source
  module Crawling
    # 1回の取得の間、リダイレクト先にも同じプロキシを使う。
    class Proxy
      MAX_ATTEMPTS = 3

      Endpoint = Data.define(:host, :port, :username, :password) do
        def http_options
          { proxy_address: host, proxy_port: port, proxy_user: username, proxy_pass: password }
        end

        # 接続情報がログや例外の文言に出ないようにする。
        def inspect
          "#<#{self.class.name}>"
        end
        alias_method :to_s, :inspect
      end

      def connect
        @endpoints ||= List.instance.sample(MAX_ATTEMPTS)
        begin
          yield @endpoints.first
        rescue ProxyError
          @endpoints.shift
          retry if @endpoints.any?
          List.instance.expire_soon
          raise
        end
      end
    end
  end
end
