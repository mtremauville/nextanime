class DropStudiosAndTags < ActiveRecord::Migration[8.1]
  def change
    drop_table :anime_studios do |t|
      t.references :title, null: false, foreign_key: true, index: false
      t.references :studio, null: false, foreign_key: true
      t.boolean :main, default: false, null: false
      t.timestamps
      t.index [ :title_id, :studio_id ], unique: true
      t.index :title_id, unique: true, where: "main", name: "index_anime_studios_on_anime_id_where_main"
    end

    drop_table :studios do |t|
      t.integer :anilist_studio_id, null: false
      t.string :name, null: false
      t.timestamps
      t.index :anilist_studio_id, unique: true
      t.index :name, unique: true
    end

    drop_table :anime_tags do |t|
      t.references :title, null: false, foreign_key: true, index: false
      t.references :tag, null: false, foreign_key: true
      t.integer :rank, null: false
      t.timestamps
      t.index [ :title_id, :tag_id ], unique: true
    end

    drop_table :tags do |t|
      t.integer :anilist_tag_id, null: false
      t.string :name, null: false
      t.string :category
      t.boolean :adult, default: false, null: false
      t.timestamps
      t.index :anilist_tag_id, unique: true
    end
  end
end
