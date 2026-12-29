class EditionFieldSetting < ApplicationRecord
  SINGLETON_ID = 1

  # 列を消すマイグレーションは、この版が動いている間に適用される。
  self.ignored_columns += ["fields"]

  def self.names
    where(id: SINGLETON_ID).pick(:names) || []
  end
end
