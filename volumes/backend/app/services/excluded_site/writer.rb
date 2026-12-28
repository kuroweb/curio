class ExcludedSite
  class Writer
    def self.call(...)
      new(...).call
    end

    def initialize(domain)
      @domain = Domain.call(domain)
    end

    def call
      ExcludedSite.transaction do
        ExcludedSite.create!(domain: @domain).tap { Article::Remover.call(Article.in_domain(@domain)) }
      end
    end
  end
end
