ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
abort("本番環境ではテストを実行できません") if Rails.env.production?
require "rspec/rails"
require_relative "support/committee"

ActiveRecord::Migration.maintain_test_schema!

RSpec.configure do |config|
  config.use_transactional_fixtures = true
  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed
end
