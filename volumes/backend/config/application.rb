require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"

Bundler.require(*Rails.groups)

require_relative "../lib/cross_site_request_guard"

module Curio
  class Application < Rails::Application
    config.load_defaults 8.1
    config.api_only = true

    # DNS リバインディングを防ぐ。空だと全ての Host を許してしまうため、APP_HOST がなければ起動に失敗させる。
    config.hosts = [ENV.fetch("APP_HOST")]
    config.middleware.use CrossSiteRequestGuard

    config.active_job.queue_adapter = :solid_queue
    config.logger = ActiveSupport::TaggedLogging.logger($stdout)
    config.log_tags = [:request_id]
    config.silence_healthcheck_path = "/up"
  end
end
