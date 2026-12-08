class CreateTitleReleases < ActiveRecord::Migration[8.1]
  def change
    create_table :title_releases do |t|
      t.references :title, null: false, foreign_key: true, index: false
      t.string :country_code, null: false
      t.string :release_type, null: false
      t.date :release_date, null: false

      t.timestamps
    end

    add_index :title_releases, %i[title_id country_code release_type release_date],
              unique: true, name: "index_title_releases_on_a_release"
    add_index :title_releases, %i[country_code release_date]
  end
end
