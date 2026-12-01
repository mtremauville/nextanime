class AddWatchLinksToTitles < ActiveRecord::Migration[8.1]
  def change
    add_column :titles, :watch_links, :jsonb, default: {}, null: false
  end
end
