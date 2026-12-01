class CreateKeywords < ActiveRecord::Migration[8.1]
  def change
    create_table :keywords do |t|
      t.integer :tmdb_keyword_id, null: false
      t.string :name, null: false

      t.timestamps
    end
    add_index :keywords, :tmdb_keyword_id, unique: true

    create_table :title_keywords do |t|
      t.references :title, null: false, foreign_key: true
      t.references :keyword, null: false, foreign_key: true

      t.timestamps
    end
    add_index :title_keywords, %i[title_id keyword_id], unique: true
  end
end
