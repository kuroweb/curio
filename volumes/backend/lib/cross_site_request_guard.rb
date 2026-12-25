# Sec-Fetch-Site は HTTPS か localhost でしか送られないので、Origin も見る。
class CrossSiteRequestGuard
  SAFE_METHODS = %w[GET HEAD OPTIONS].freeze
  FORBIDDEN_BODY = { error: "cross_site_request" }.to_json.freeze

  def initialize(app)
    @app = app
  end

  def call(env)
    request = ActionDispatch::Request.new(env)
    return @app.call(env) if SAFE_METHODS.include?(request.request_method) || same_origin?(request)

    [403, { "content-type" => "application/json; charset=utf-8" }, [FORBIDDEN_BODY]]
  end

  private

  def same_origin?(request)
    fetch_site = request.get_header("HTTP_SEC_FETCH_SITE")
    origin = request.get_header("HTTP_ORIGIN")
    # ブラウザは変更の要求に必ず Origin を付けるので、両方ない要求は画面からの操作ではない。
    return false if fetch_site.nil? && origin.nil?

    [nil, "same-origin"].include?(fetch_site) && [nil, request.base_url].include?(origin)
  end
end
