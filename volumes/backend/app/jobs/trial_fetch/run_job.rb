class TrialFetch
  # 利用者が画面で結果を待っていて、やり直しも画面からできるので、再試行しない。
  class RunJob < ApplicationJob
    TIME_LIMIT = 60.seconds
    MAX_WAIT = 30.seconds

    queue_as :fetch
    limits_concurrency key: ->(id) { Site.host_of(TrialFetch.find(id).url) }, group: "Site", duration: 2.minutes

    def perform(id)
      trial_fetch = TrialFetch.find_by(id:, finished_at: nil)
      run(trial_fetch) if trial_fetch
    end

    private

    def run(trial_fetch)
      runner = Runner.new(trial_fetch)
      Timeout.timeout(TIME_LIMIT) { runner.call }
    rescue Site::Reservation::UnavailableError => e
      available_at = e.turn_at || e.available_at
      return retry_job(wait_until: available_at) if available_at <= MAX_WAIT.from_now

      runner.fail_with("相手サイトへの接続を控えています。約#{((available_at - Time.current) / 60).ceil}分後に試してください")
    rescue StandardError
      runner.fail_with("想定外のエラーで取得できませんでした")
      raise
    end
  end
end
