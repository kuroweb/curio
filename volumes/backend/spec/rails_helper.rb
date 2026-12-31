ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
abort("本番環境ではテストを実行できません") if Rails.env.production?
require "rspec/rails"
require "webmock/rspec"
require_relative "support/committee"
require_relative "support/fake_proxy"
require_relative "support/feed_helper"
require_relative "support/field_helper"
require_relative "support/image_helper"
require_relative "support/json_log_helper"
require_relative "support/llm_helper"
require_relative "support/tab_helper"

ActiveRecord::Migration.maintain_test_schema!

RSpec.configure do |config|
  config.include ActiveSupport::Testing::TimeHelpers
  config.use_transactional_fixtures = true
  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed
end
