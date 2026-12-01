class RenameTagWeightsToKeywordWeights < ActiveRecord::Migration[8.1]
  def change
    rename_column :taste_profiles, :tag_weights, :keyword_weights
  end
end
