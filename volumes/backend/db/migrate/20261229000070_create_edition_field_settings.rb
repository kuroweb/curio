class CreateEditionFieldSettings < ActiveRecord::Migration[8.1]
  def change
    create_table :edition_field_settings, comment: "紙面の重要度を判断するときに重視する分野の、画面での指定。1行だけを持つ" do |t|
      t.string :fields, comment: "分野を並べた文。NULL は画面で指定していない"
      t.timestamps
    end
  end
end
