class Article
  module EditionFieldSetting
    # 記事の分野の名前が変わったら、重視する分野に指定してある同じ名前も変える。
    class Renamer
      def self.call(...)
        new(...).call
      end

      def initialize(from:, to:)
        @from = Field.normalize(from)
        @to = to
      end

      def call
        ::EditionFieldSetting.transaction do
          setting = ::EditionFieldSetting.lock.find_by(id: ::EditionFieldSetting::SINGLETON_ID)
          setting&.update!(names: renamed(setting.names))
        end
      end

      private

      def renamed(names)
        names.map { |name| Field.normalize(name) == @from ? @to : name }.uniq { |name| Field.normalize(name) }
      end
    end
  end
end
