class RemoveFieldsFromEditionFieldSettings < ActiveRecord::Migration[8.1]
  def change
    remove_column :edition_field_settings, :fields, :string, comment: "names に分ける前の、分野を並べた文。もう使わない"
  end
end
