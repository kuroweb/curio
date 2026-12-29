module FieldHelper
  def create_field(name, *articles, **attributes)
    Field.create!(name:, normalized_name: Field.normalize(name), **attributes).tap do |field|
      articles.each { |article| article.article_fields.create!(field:, position: article.article_fields.count + 1) }
    end
  end

  def field_names(article)
    article.reload.fields.map(&:name)
  end
end

RSpec.configure { |config| config.include FieldHelper }
