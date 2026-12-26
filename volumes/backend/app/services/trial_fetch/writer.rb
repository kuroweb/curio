class TrialFetch
  class Writer
    def self.call(...)
      new(...).call
    end

    def initialize(url)
      @url = url
    end

    def call
      url = Source::FeedUrl.call(@url)
      TrialFetch.transaction do
        TrialFetch.create!(url:).tap { |trial_fetch| RunJob.perform_later(trial_fetch.id) }
      end
    end
  end
end
