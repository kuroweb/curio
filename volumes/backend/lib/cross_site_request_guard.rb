# 本人のブラウザが開いた他サイトのページから、curio へ変更の要求が送られるのを防ぐ。
#
# Sec-Fetch-Site は HTTPS か localhost でしか送られないので、Origin も見る。
# 両方あるときは、両方が同じオリジンを示していなければ拒否する。
# 両方ないときも拒否する。ブラウザは変更の要求に必ず Origin を付けるので、画面からの操作は
# 影響を受けず、出所の分からない要求を通す理由がない。curl などで試すときは Origin を付ける。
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
    return false if fetch_site.nil? && origin.nil?

    [nil, "same-origin"].include?(fetch_site) && [nil, request.base_url].include?(origin)
  end
end
