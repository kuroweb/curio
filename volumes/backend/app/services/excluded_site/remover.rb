class ExcludedSite
  class Remover
    def self.call(...)
      new(...).call
    end

    def initialize(excluded_site)
      @excluded_site = excluded_site
    end

    # 相手サイトの応答が変わっていなくても、次の取得で記事を取り込めるようにする。
    def call
      ExcludedSite.transaction do
        @excluded_site.destroy!
        Source.order(:id).lock.each { |source| source.update!(etag: nil, last_modified: nil, content_digest: nil) }
      end
    end
  end
end
