class AddEnrichedAtToTitles < ActiveRecord::Migration[8.1]
  def change
    add_column :titles, :enriched_at, :datetime
  end
end
