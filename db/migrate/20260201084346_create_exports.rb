class CreateExports < ActiveRecord::Migration[7.0]
  def change
    create_table :exports do |t|
      t.string :filename
      t.string :status
      t.text :filters

      t.timestamps
    end
  end
end
