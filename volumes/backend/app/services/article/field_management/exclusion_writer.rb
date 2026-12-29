class Article
  module FieldManagement
    # 分野を外すか、戻す。戻したときに元どおり出せるよう、記事に付けた記録は消さない。
    class ExclusionWriter
      def self.call(...)
        new(...).call
      end

      def initialize(field, excluded:)
        @field = field
        @excluded = excluded
      end

      def call
        Field.transaction do
          Field.lock_names
          @field.reload
          @field.update!(excluded_at: @excluded ? Time.current : nil) unless @field.excluded? == @excluded
        end
      end
    end
  end
end
