Rails.application.configure do
  config.enable_reloading = false
  config.eager_load = ENV["CI"].present?
  config.consider_all_requests_local = true
  config.cache_store = :null_store
  config.logger = ActiveSupport::Logger.new(Rails.root.join("log/test.log"))
  config.hosts = ["www.example.com"]
  config.action_dispatch.show_exceptions = :rescuable
  config.active_support.deprecation = :stderr
  config.action_controller.raise_on_missing_callback_actions = true
end
