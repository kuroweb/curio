class TrialFetch
  class Cleaner
    def self.call(...)
      new(...).call
    end

    def call
      TrialFetch.expired.in_batches.delete_all
    end
  end
end
