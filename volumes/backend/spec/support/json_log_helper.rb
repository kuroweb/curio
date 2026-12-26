require_relative "../../lib/json_log"
require_relative "../../lib/json_log/solid_queue_log_subscriber"

module JsonLogHelper
  def capture_json_log
    output = StringIO.new
    logger = ActiveSupport::Logger.new(output, formatter: JsonLog::Formatter.new)
    [Rails, SolidQueue].each { |target| allow(target).to receive(:logger).and_return(logger) }
    yield
    output.string.lines.map { |line| JSON.parse(line, symbolize_names: true) }
  ensure
    Rails.event.clear_context
  end
end

RSpec::Matchers.define_negated_matcher :exclude, :include

RSpec.configure do |config|
  config.include JsonLogHelper

  config.around(:each, :json_log) do |example|
    subscribers = { JsonLog::RequestLogger::RescuedExceptionSubscriber => :action_controller,
                    JsonLog::JobLogSubscriber => :active_job, JsonLog::SolidQueueLogSubscriber => :solid_queue }
    subscribers.each { |subscriber, namespace| subscriber.attach_to(namespace, inherit_all: true) }
    example.run
  ensure
    subscribers.each { |subscriber, namespace| subscriber.detach_from(namespace) }
  end
end
