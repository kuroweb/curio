class TrialFetch
  class Writer
    def self.call(...)
      new(...).call
    end

    def initialize(attributes)
      @attributes = attributes.to_h.symbolize_keys
    end

    def call
      fetch_method = @attributes.fetch(:fetch_method, "rss")
      url = Source::FetchTarget.call(fetch_method, **@attributes.slice(*Source::FetchTarget::ATTRIBUTES))[:url]
      TrialFetch.transaction do
        TrialFetch.create!(fetch_method:, url:).tap { |trial_fetch| RunJob.perform_later(trial_fetch.id) }
      end
    end
  end
end
