# 日時の列をタイムゾーン付き（timestamptz）で作る。
ActiveSupport.on_load(:active_record_postgresqladapter) do
  self.datetime_type = :timestamptz
end
