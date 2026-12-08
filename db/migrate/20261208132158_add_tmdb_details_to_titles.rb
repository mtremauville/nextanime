class AddTmdbDetailsToTitles < ActiveRecord::Migration[8.1]
  def change
    add_column :titles, :runtime, :integer
    add_column :titles, :status, :string
    add_column :titles, :number_of_seasons, :integer
    add_column :titles, :number_of_episodes, :integer
    add_column :titles, :next_air_date, :date
  end
end
