class AddNamesToEditionFieldSettings < ActiveRecord::Migration[8.1]
  SEPARATOR = /[、､,，]/

  # 反映中に動いている古い版と、前の版に戻したときのために、fields は残す。
  def up
    add_column :edition_field_settings, :names, :string, array: true, null: false, default: [],
                                                         comment: "重視する分野の名前。足した順。空は指定していない"
    change_column_comment :edition_field_settings, :fields, "names に分ける前の、分野を並べた文。もう使わない"
    split_fields
  end

  def down
    execute "UPDATE edition_field_settings SET fields = NULLIF(array_to_string(names, '、'), '')"
    change_column_comment :edition_field_settings, :fields, "分野を並べた文。NULL は画面で指定していない"
    remove_column :edition_field_settings, :names
  end

  private

  # いまの指定を失わないよう、長すぎる名前も多すぎる名前も、そのまま移す。
  def split_fields
    select_rows("SELECT id, fields FROM edition_field_settings WHERE fields IS NOT NULL").each do |id, fields|
      names = fields.split(SEPARATOR).map(&:squish).reject(&:empty?).uniq { |name| normalize(name) }
      next if names.empty?

      quoted = names.map { |name| connection.quote(name) }.join(", ")
      execute "UPDATE edition_field_settings SET names = ARRAY[#{quoted}]::varchar[] WHERE id = #{id}"
    end
  end

  def normalize(name)
    name.unicode_normalize(:nfkc).downcase.gsub(/[[:space:]]/, "")
  end
end
