module JsonLog
  class SolidQueueLogSubscriber < SolidQueue::LogSubscriber
    # Solid Queue の job_id は、Active Job の ID ではなく、ジョブのテーブルの ID を指す。
    FIELD_NAMES = { job_id: :queue_job_id, job_ids: :queue_job_ids, active_job_id: :job_id, name: :process }.freeze

    private

    def formatted_event(event, action:, error: nil, **attributes)
      { msg: "Solid Queue: #{action}", **attributes.transform_keys(FIELD_NAMES),
        duration_ms: event.duration.round(1), **error }
    end

    def formatted_error(error)
      JsonLog.error_fields(error)
    end
  end
end
