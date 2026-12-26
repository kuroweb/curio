class Site
  class Reservation
    MIN_INTERVAL = 10.seconds
    LEASE_PERIOD = 1.minute

    class UnavailableError < StandardError
      attr_reader :available_at

      def initialize(available_at)
        @available_at = available_at
        super("相手サイトに接続できるのは #{available_at.iso8601} 以降です")
      end
    end

    def self.acquire(host)
      now = Time.current
      Site.insert({ host:, next_available_at: now }, unique_by: :host) # rubocop:disable Rails/SkipsModelValidations -- 同時に作っても1行にする
      site = Site.find_by!(host:)
      site.with_lock do
        available_at = [site.next_available_at, site.leased_until].compact.max
        raise UnavailableError, available_at if available_at > now

        site.update!(leased_until: now + LEASE_PERIOD)
      end
      new(site)
    end

    def initialize(site)
      @site_id = site.id
      @leased_until = site.leased_until
      @postponed_until = nil
    end

    def postpone(time)
      @postponed_until = time
    end

    # 期限が切れて他の処理が使い始めていたら、その予約は解放しない。
    def release
      next_available_at = [MIN_INTERVAL.from_now, @postponed_until].compact.max
      Site.where(id: @site_id, leased_until: @leased_until)
          .update_all(next_available_at:, leased_until: nil, updated_at: Time.current) # rubocop:disable Rails/SkipsModelValidations -- 期限が変わっていないときだけ1文で更新する
    end
  end
end
