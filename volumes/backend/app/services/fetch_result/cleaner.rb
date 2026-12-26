class FetchResult
  class Cleaner
    def self.call(...)
      new(...).call
    end

    def call
      FetchResult.expired.in_batches.delete_all
    end
  end
end
