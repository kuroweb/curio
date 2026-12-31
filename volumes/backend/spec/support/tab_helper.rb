module TabHelper
  def create_tab(name = "暮らし", fields: [], sources: [])
    ArticleTab.create!(name:, position: ArticleTab.count + 1, fields:, sources:)
  end
end

RSpec.configure { |config| config.include TabHelper }
