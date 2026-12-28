class Source
  class Remover
    def self.call(...)
      new(...).call
    end

    def initialize(source)
      @source = source
    end

    def call
      @source.with_lock do
        Article::Remover.call(Article.only_in_source(@source.id))
        [Entry, FetchResult, FetchHistory].each { |model| model.where(source_id: @source.id).delete_all }
        @source.destroy!
      end
    end
  end
end
