class TrialFetch
  class Runner
    MAX_TITLES = 20

    def self.call(...)
      new(...).call
    end

    def initialize(trial_fetch)
      @trial_fetch = trial_fetch
    end

    def call
      items = Source::Crawling::Parser.for(@trial_fetch.fetch_method)
                                      .call(Source::Crawling::Crawler.call(@trial_fetch.url),
                                            link_selector: @trial_fetch.link_selector)
      finish(item_count: items.size, titles: items.first(MAX_TITLES).map(&:title))
    rescue Source::Crawling::Error => e
      fail_with(e.message)
    end

    def fail_with(message)
      finish(error: message)
    end

    private

    def finish(attributes)
      @trial_fetch.update!(finished_at: Time.current, **attributes)
    end
  end
end
