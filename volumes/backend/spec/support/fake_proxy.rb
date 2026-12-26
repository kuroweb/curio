# 手元で待ち受け、受け取った要求を記録して、決めた応答を返すプロキシ。
class FakeProxy
  attr_reader :requests

  def initialize(response = "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok", &after_response)
    @response = response
    @after_response = after_response
    @requests = []
    @server = TCPServer.new("127.0.0.1", 0)
    @port = @server.addr[1]
    @thread = Thread.new { loop { serve(@server.accept) } }
  end

  def endpoint(username: "proxy-user", password: "proxy-pass")
    Source::Crawling::Proxy::Endpoint.new(host: "127.0.0.1", port: @port, username:, password:)
  end

  # 待ち受けていたポートだけを残し、接続を断られる状態にする。
  def stop
    @thread.kill
    @server.close unless @server.closed?
  end

  private

  def serve(socket)
    @requests << socket.gets("\r\n\r\n")
    socket.write(@response)
    @after_response&.call(socket)
  rescue SystemCallError, IOError, OpenSSL::SSL::SSLError
    nil
  ensure
    socket.close
  end
end
