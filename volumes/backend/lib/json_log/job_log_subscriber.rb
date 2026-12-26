module JsonLog
  class JobLogSubscriber < ActiveSupport::LogSubscriber
    LEVELS = { "succeeded" => :info, "retried" => :info, "discarded" => :warn, "failed" => :error }.freeze

    delegate :logger, to: Rails

    def perform_start(event)
      Rails.event.set_context(**job_fields(event).slice(:job, :job_id))
    end

    # 登録し直したときと捨てたときは、perform のイベントでは成功と見分けられない。
    def enqueue_retry(event)
      Rails.event.set_context(result: "retried", exception: event.payload[:error])
    end

    def discard(event)
      Rails.event.set_context(result: "discarded", exception: event.payload[:error])
    end

    def perform(event)
      failure = event.payload[:exception_object]
      context = Rails.event.context
      result = failure ? "failed" : context.fetch(:result, "succeeded")
      exception = failure || context[:exception]
      job = job_fields(event)
      logger.public_send(LEVELS.fetch(result),
                         { msg: "#{job[:job]} #{result}", **job, result:, duration_ms: event.duration.round(1),
                           **(exception ? JsonLog.error_fields(exception) : {}) })
    end

    private

    def job_fields(event)
      job = event.payload[:job]
      { job: job.class.name, job_id: job.job_id, queue: job.queue_name, queue_job_id: job.provider_job_id }
    end
  end
end
