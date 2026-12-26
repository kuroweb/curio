# Rails の既定ではタイムゾーンのない timestamp になるため、timestamptz にする。
ActiveSupport.on_load(:active_record_postgresqladapter) do
  self.datetime_type = :timestamptz
end
