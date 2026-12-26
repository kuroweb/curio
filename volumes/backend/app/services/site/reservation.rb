class Site
  class Reservation
    MIN_INTERVAL = 10.seconds
    LEASE_PERIOD = 1.minute
    # 前の接続にかかる時間の分だけ、最短間隔より広く空ける。
    TURN_INTERVAL = 15.seconds
    MAX_WAIT_FOR_TURN = 5.minutes

    # turn_at は割り当てた順番の時刻。相手サイトが長く接続を断っていて、順番を割り当てなければ nil。
    class UnavailableError < StandardError
      attr_reader :available_at, :turn_at

      def initialize(available_at:, turn_at:)
        @available_at = available_at
        @turn_at = turn_at
        super("相手サイトに接続できるのは #{(turn_at || available_at).iso8601} 以降です")
      end
    end

    def self.acquire(host)
      now = Time.current
      Site.insert({ host:, next_available_at: now }, unique_by: :host) # rubocop:disable Rails/SkipsModelValidations -- 同時に作っても1行にする
      site = Site.find_by!(host:)
      unavailable = site.with_lock do
        available_at = [site.next_available_at, site.leased_until].compact.max
        next wait_for(site, available_at) if available_at > now

        site.update!(leased_until: now + LEASE_PERIOD)
        nil
      end
      raise unavailable if unavailable

      new(site)
    end

    # 待つ処理をすべて同じ時刻に動かすと、1つを除いて待ち直しになるので、時刻をずらす。
    def self.wait_for(site, available_at)
      return UnavailableError.new(available_at:, turn_at: nil) if available_at > MAX_WAIT_FOR_TURN.from_now

      turn_at = [available_at, site.last_turn_at&.+(TURN_INTERVAL)].compact.max
      site.update!(last_turn_at: turn_at)
      UnavailableError.new(available_at:, turn_at:)
    end
    private_class_method :wait_for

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
